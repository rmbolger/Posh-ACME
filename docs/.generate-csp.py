#!/usr/bin/env python3
"""Print an HAProxy CSP rule and review candidates for a local deployment branch."""

import argparse
import base64
import hashlib
import io
import subprocess
import sys
import tarfile
from collections import defaultdict
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit


DIRECTIVE_SOURCES = (
    ("default-src", ("'self'",)),
    ("style-src", ("https://fonts.googleapis.com/css", "'self'")),
    (
        "script-src",
        (
            "static.cloudflareinsights.com", # Cloudflare Insights script injected at edge
            "'self'",
        )
    ),
    (
        "img-src",
        (
            "https://github.com/rmbolger/Posh-ACME/workflows/Pester%20Tests/badge.svg",
            "https://twemoji.maxcdn.com",
            "https://cdn.jsdelivr.net/npm/twemoji",
            "https://cdn.jsdelivr.net/gh/jdecked/twemoji@16.0.1/assets/svg/",
            "data:",
            "'self'",
        ),
    ),
    ("font-src", ("https://fonts.gstatic.com", "'self'")),
    (
        "connect-src",
        (
            "https://api.github.com/repos/rmbolger/Posh-ACME",
            "https://api.github.com/repos/rmbolger/Posh-ACME/releases/latest",
            "'self'",
        ),
    ),
)

JAVASCRIPT_TYPES = {
    "application/ecmascript",
    "application/javascript",
    "application/x-ecmascript",
    "application/x-javascript",
    "text/ecmascript",
    "text/javascript",
    "text/javascript1.0",
    "text/javascript1.1",
    "text/javascript1.2",
    "text/javascript1.3",
    "text/javascript1.4",
    "text/javascript1.5",
    "text/jscript",
    "text/livescript",
    "text/x-ecmascript",
    "text/x-javascript",
}

RESOURCE_ATTRIBUTES = {
    "script": {"src": "script-src"},
    "img": {"src": "img-src", "srcset": "img-src"},
    "iframe": {"src": "frame-src"},
    "frame": {"src": "frame-src"},
    "audio": {"src": "media-src"},
    "video": {"src": "media-src", "poster": "img-src"},
    "track": {"src": "media-src"},
    "embed": {"src": "object-src"},
    "object": {"data": "object-src"},
}

VOID_ELEMENTS = {
    "area",
    "base",
    "br",
    "col",
    "embed",
    "hr",
    "img",
    "input",
    "link",
    "meta",
    "param",
    "source",
    "track",
    "wbr",
}


class InlineContentParser(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=False)
        self.hashes = defaultdict(set)
        self.unsafe_hashes = set()
        self.external_sources = defaultdict(set)
        self.unsupported = []
        self.active_tag = None
        self.active_content = []
        self.element_stack = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        self._collect_external_sources(tag, attributes)
        if "style" in attributes:
            value = (attributes["style"] or "").encode("utf-8")
            digest = base64.b64encode(hashlib.sha256(value).digest()).decode("ascii")
            self.hashes["style-src"].add(f"'sha256-{digest}'")
            self.unsafe_hashes.add("style-src")
        if any(name.startswith("on") and len(name) > 2 for name in attributes):
            self.unsupported.append(f"inline event handler on <{tag}>")

        if tag == "script" and "src" not in attributes:
            script_type = attributes.get("type", "").split(";", 1)[0].strip().lower()
            if not script_type or script_type == "module" or script_type in JAVASCRIPT_TYPES:
                self.active_tag = "script"
                self.active_content = []
        elif tag == "style":
            self.active_tag = "style"
            self.active_content = []

        if tag not in VOID_ELEMENTS:
            self.element_stack.append(tag)

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
        self.handle_endtag(tag)

    def handle_data(self, data):
        if self.active_tag:
            self.active_content.append(data)

    def handle_endtag(self, tag):
        if tag == self.active_tag:
            content = "".join(self.active_content).encode("utf-8")
            digest = base64.b64encode(hashlib.sha256(content).digest()).decode("ascii")
            self.hashes[f"{self.active_tag}-src"].add(f"'sha256-{digest}'")
            self.active_tag = None
            self.active_content = []
        for index in range(len(self.element_stack) - 1, -1, -1):
            if self.element_stack[index] == tag:
                del self.element_stack[index:]
                break

    def _collect_external_sources(self, tag, attributes):
        resource_attributes = RESOURCE_ATTRIBUTES
        if tag == "source":
            directive = "img-src" if "picture" in self.element_stack else "media-src"
            attributes_to_check = {"src": directive, "srcset": directive}
        else:
            attributes_to_check = resource_attributes.get(tag, {})

        for attribute, directive in attributes_to_check.items():
            value = attributes.get(attribute)
            if not value:
                continue
            values = (
                [part.strip().split(None, 1)[0] for part in value.split(",") if part.strip()]
                if attribute == "srcset"
                else [value]
            )
            for url in values:
                source = csp_source_for_url(url)
                if source:
                    self.external_sources[directive].add(source)

        if tag != "link":
            return

        relations = set((attributes.get("rel") or "").lower().split())
        directive = None
        if "stylesheet" in relations:
            directive = "style-src"
        elif "modulepreload" in relations:
            directive = "script-src"
        elif "preload" in relations:
            directive = {
                "audio": "media-src",
                "document": "frame-src",
                "fetch": "connect-src",
                "font": "font-src",
                "image": "img-src",
                "script": "script-src",
                "style": "style-src",
                "track": "media-src",
                "video": "media-src",
            }.get((attributes.get("as") or "").lower())
        elif relations.intersection(
            {"apple-touch-icon", "icon", "mask-icon", "shortcut"}
        ):
            directive = "img-src"
        elif "manifest" in relations:
            directive = "manifest-src"

        if directive:
            source = csp_source_for_url(attributes.get("href") or "")
            if source:
                self.external_sources[directive].add(source)


def csp_source_for_url(url):
    url = url.strip()
    if url.startswith("//"):
        url = f"https:{url}"
    parsed = urlsplit(url)
    if parsed.scheme.lower() not in {"http", "https"} or not parsed.hostname:
        return None
    try:
        port = parsed.port
    except ValueError:
        return None

    hostname = parsed.hostname.lower()
    if ":" in hostname:
        hostname = f"[{hostname}]"
    authority = f"{hostname}:{port}" if port else hostname
    return f"{parsed.scheme.lower()}://{authority}{parsed.path or '/'}"


def source_covers_url(source, url):
    parsed_source = urlsplit(source)
    parsed_url = urlsplit(url)
    if (
        parsed_source.scheme.lower() != parsed_url.scheme.lower()
        or parsed_source.hostname is None
        or parsed_source.hostname.lower() != (parsed_url.hostname or "").lower()
    ):
        return False
    try:
        source_port = parsed_source.port
        url_port = parsed_url.port
    except ValueError:
        return False
    default_ports = {"http": 80, "https": 443}
    if source_port or url_port:
        if (source_port or default_ports.get(parsed_source.scheme.lower())) != (
            url_port or default_ports.get(parsed_url.scheme.lower())
        ):
            return False

    source_path = parsed_source.path
    if not source_path:
        return True
    if source_path.endswith("/"):
        return parsed_url.path.startswith(source_path)
    return parsed_url.path == source_path


def find_uncovered_sources(external_sources):
    configured_sources = dict(DIRECTIVE_SOURCES)
    uncovered = defaultdict(set)
    for directive, urls in external_sources.items():
        sources = configured_sources.get(
            directive, configured_sources.get("default-src", ())
        )
        for url in urls:
            if not any(source_covers_url(source, url) for source in sources):
                uncovered[directive].add(url)
    return uncovered


def repository_root():
    result = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"],
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
        cwd=Path(__file__).resolve().parent,
    )
    return Path(result.stdout.strip())


def load_branch_html(root, branch):
    branch_ref = f"refs/heads/{branch}"
    check = subprocess.run(
        ["git", "show-ref", "--verify", "--quiet", branch_ref],
        cwd=root,
        check=False,
    )
    if check.returncode:
        raise ValueError(f"Local branch {branch!r} does not exist.")

    revision = subprocess.run(
        ["git", "rev-parse", "--verify", f"{branch_ref}^{{commit}}"],
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
        cwd=root,
    ).stdout.strip()
    archive = subprocess.run(
        ["git", "archive", "--format=tar", revision],
        check=True,
        capture_output=True,
        cwd=root,
    ).stdout

    html_files = 0
    hashes = defaultdict(set)
    unsafe_hashes = set()
    external_sources = defaultdict(set)
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:") as tar:
        for member in tar:
            if not member.isfile() or not member.name.lower().endswith(".html"):
                continue
            stream = tar.extractfile(member)
            if stream is None:
                raise OSError(f"Unable to read {member.name!r} from branch {branch!r}.")
            try:
                text = stream.read().decode("utf-8-sig")
            except UnicodeDecodeError as exc:
                raise ValueError(f"{member.name!r} is not valid UTF-8 HTML.") from exc

            parser = InlineContentParser()
            parser.feed(text)
            parser.close()
            if parser.unsupported:
                details = ", ".join(sorted(set(parser.unsupported)))
                raise ValueError(
                    f"{member.name!r} contains unsupported inline content: {details}."
                )
            for directive, values in parser.hashes.items():
                hashes[directive].update(values)
            unsafe_hashes.update(parser.unsafe_hashes)
            for directive, values in parser.external_sources.items():
                external_sources[directive].update(values)
            html_files += 1

    if not html_files:
        raise ValueError(f"No HTML files found in local branch {branch!r}.")
    return html_files, hashes, unsafe_hashes, external_sources


def make_policy(hashes, unsafe_hashes):
    directives = []
    for directive, sources in DIRECTIVE_SOURCES:
        extra_hashes = sorted(hashes.get(directive, ()))
        unsafe_hash_source = ("'unsafe-hashes'",) if directive in unsafe_hashes else ()
        directives.append(
            " ".join((directive, *sources, *unsafe_hash_source, *extra_hashes))
        )
    return "; ".join(directives)


def escape_haproxy_format_string(value):
    return value.replace("%", "%%")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--branch",
        default="docsite",
        help="local deployment branch to scan (default: docsite)",
    )
    parser.add_argument(
        "--enforce",
        action="store_true",
        help="generate Content-Security-Policy instead of report-only",
    )
    args = parser.parse_args()

    try:
        root = repository_root()
        html_files, hashes, unsafe_hashes, external_sources = load_branch_html(
            root, args.branch
        )
    except subprocess.CalledProcessError as exc:
        detail = exc.stderr
        if isinstance(detail, bytes):
            detail = detail.decode("utf-8", errors="replace")
        print(
            f"Error running {exc.cmd!r}: {(detail or str(exc)).strip()}",
            file=sys.stderr,
        )
        return 1
    except (OSError, tarfile.TarError, ValueError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1

    header = (
        "Content-Security-Policy"
        if args.enforce
        else "Content-Security-Policy-Report-Only"
    )
    policy = make_policy(hashes, unsafe_hashes)
    haproxy_policy = escape_haproxy_format_string(policy)
    print(f'http-response set-header {header} "{haproxy_policy}"')
    print(
        f"Scanned {html_files} HTML files on {args.branch}; found "
        f"{len(hashes['script-src'])} inline script hashes and "
        f"{len(hashes['style-src'])} inline style hashes.",
        file=sys.stderr,
    )
    uncovered_sources = find_uncovered_sources(external_sources)
    if uncovered_sources:
        print(
            "External CSP source candidates (review before adding):",
            file=sys.stderr,
        )
        for directive in sorted(uncovered_sources):
            for source in sorted(uncovered_sources[directive]):
                print(f"  {directive}: {source}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
