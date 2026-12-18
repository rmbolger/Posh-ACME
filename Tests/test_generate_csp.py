import base64
import hashlib
import runpy
import unittest
from pathlib import Path


_script = runpy.run_path(
    str(Path(__file__).resolve().parents[1] / "docs" / ".generate-csp.py")
)
InlineContentParser = _script["InlineContentParser"]
escape_haproxy_format_string = _script["escape_haproxy_format_string"]
find_uncovered_sources = _script["find_uncovered_sources"]
make_policy = _script["make_policy"]


def _hash(content):
    digest = base64.b64encode(hashlib.sha256(content.encode("utf-8")).digest()).decode(
        "ascii"
    )
    return f"'sha256-{digest}'"


class CspGeneratorTests(unittest.TestCase):
    def test_escapes_percent_signs_for_haproxy_format_strings(self):
        self.assertEqual(
            escape_haproxy_format_string(
                "Pester%20Tests and encoded %2F paths"
            ),
            "Pester%%20Tests and encoded %%2F paths",
        )

    def test_hashes_only_executable_inline_scripts_and_style_blocks(self):
        parser = InlineContentParser()
        parser.feed(
            '<script data-test="yes">if (left < right) { run(); }</script>'
            '<script type="application/json">{"page": 1}</script>'
            '<script src="/assets/app.js">ignored()</script>'
            "<style>\nbody { color: red; }\n</style>"
        )
        parser.close()

        self.assertEqual(
            parser.hashes["script-src"],
            {_hash("if (left < right) { run(); }")},
        )
        self.assertEqual(parser.hashes["style-src"], {_hash("\nbody { color: red; }\n")})

    def test_style_attributes_are_hashed_with_unsafe_hashes(self):
        parser = InlineContentParser()
        parser.feed('<td style="text-align: center;">Example</td>')
        parser.close()

        self.assertEqual(parser.hashes["style-src"], {_hash("text-align: center;")})
        self.assertEqual(parser.unsafe_hashes, {"style-src"})
        policy = make_policy(parser.hashes, parser.unsafe_hashes)
        self.assertIn("style-src ", policy)
        self.assertIn("'unsafe-hashes'", policy)

    def test_inline_event_handlers_are_rejected(self):
        parser = InlineContentParser()
        parser.feed('<button onclick="run()">Run</button>')
        parser.close()

        self.assertEqual(parser.unsupported, ["inline event handler on <button>"])

    def test_external_source_candidates_are_reported_by_directive(self):
        parser = InlineContentParser()
        parser.feed(
            '<script src="https://scripts.example.test/app.js"></script>'
            '<link rel="stylesheet" '
            'href="https://fonts.googleapis.com/css?family=Example">'
            '<link rel="preconnect" href="https://fonts.gstatic.com">'
            '<img src="https://github.com/rmbolger/Posh-ACME/logo.svg">'
            '<img src="https://github.com/rmbolger/Posh-ACME/workflows/'
            'Pester%20Tests/badge.svg">'
            '<img src="https://cdn.jsdelivr.net/gh/jdecked/twemoji@16.0.1/'
            'assets/svg/1f600.svg">'
            '<picture><source srcset="https://images.example.test/photo.avif 1x, '
            'https://images.example.test/photo@2x.avif 2x"></picture>'
        )
        parser.close()

        uncovered = find_uncovered_sources(parser.external_sources)
        self.assertEqual(
            uncovered["script-src"],
            {"https://scripts.example.test/app.js"},
        )
        self.assertEqual(
            uncovered["img-src"],
            {
                "https://github.com/rmbolger/Posh-ACME/logo.svg",
                "https://images.example.test/photo.avif",
                "https://images.example.test/photo@2x.avif",
            },
        )
        self.assertNotIn("style-src", uncovered)
        self.assertNotIn("connect-src", uncovered)


if __name__ == "__main__":
    unittest.main()
