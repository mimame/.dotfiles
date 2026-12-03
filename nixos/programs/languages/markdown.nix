# This module defines packages for Markdown processing and tooling.
{
  pkgs,
  ...
}:

{
  environment.systemPackages =
    with pkgs;
    [
      inlyne # A fast and feature-rich Markdown viewer
    ]
    ++ (with pkgs.unstable; [
      markdownlint-cli2 # A fast, flexible, and configurable Markdown linter
      marksman # Markdown language server
      mdbook # A command line tool to create books from Markdown files
      mdbook-linkcheck2 # Link checker, off until a book sets [output.linkcheck2]
      mdl # Markdown lint tool
      rumdl # Markdown linter and formatter
    ]);
}
