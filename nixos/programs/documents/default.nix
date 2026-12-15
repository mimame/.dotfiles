# ----------------------------------------------------------------------------
# Document Tools
#
# PDF tools, office suites, diagramming, spell/grammar checking, and OCR.
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs.unstable; [
    # --- PDF Tools ---
    pdfarranger # Rearrange PDF pages (GUI)
    pdfcraft # Open-source PDF workbench (read, organize, secure documents)
    pdfsam-basic # Split and merge PDFs
    pdftk # PDF toolkit (CLI)
    poppler-utils # PDF utilities (pdftotext, pdfimages)
    qpdf # Structural PDF transformation
    tdf # TUI-based PDF viewer (terminal preview)
    mupdf # Minimal PDF/XPS/CBZ viewer (MuPDF engine, vi-style keys)
    zathura # Minimal PDF viewer (wrapper bundles pdf-mupdf/djvu/ps/cb plugins)
    xournalpp # PDF annotation tool

    # --- Office Suites ---
    # WHY ONLYOFFICE: Superior Microsoft Office format compatibility (.docx, .xlsx, .pptx)
    # compared to LibreOffice. Critical for professional document exchange.
    onlyoffice-desktopeditors # Office suite (text, spreadsheet, presentation)
    papers # Academic paper management
    pandoc # Universal document converter

    # --- Diagramming ---
    graphviz # Graph visualization
    mermaid-cli # Diagram generation from text
    plantuml # UML diagramming

    # --- Spell & Grammar Checking ---
    hunspell # Spell checker
    hunspellDicts.en-us-large # English dictionary
    hunspellDicts.es-es # Spanish dictionary
    hunspellDicts.fr-moderne # French dictionary
    hyphen # Hyphenation engine
    languagetool # Grammar and style checker

    # --- Document Utilities ---
    ghostscript # PostScript and PDF interpreter
    tesseract5 # OCR engine
    ocrmypdf # OCR text layer for scanned PDFs (simple-scan postprocessing)
  ];
}
