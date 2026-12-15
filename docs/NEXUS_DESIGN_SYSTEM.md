# Nexus design additions

Extend the existing FITORA design tokens, bundled Playfair/Manrope fonts, 34 palettes, reduced-motion behavior and [Eternity rules](ETERNITY_DESIGN_SYSTEM.md). No new theme or decorative asset is needed for this milestone.

Project Library is an editorial index: a quiet eyebrow, two-line headline, one search field, wrapping type filters, an honest result count and concise rows with real project titles/type/details. Type icons and words provide non-color identification. One row action resumes the project. Avoid fabricated thumbnails, last-opened timestamps or popularity badges.

The layout caps content at 1000 logical pixels and scrolls on phones. Filter chips and actions wrap, labels inherit text scaling, details truncate after three lines and full project titles remain available. Batch controls expose how many records remain. Empty searches explain how to recover; module errors explain that saved data was preserved. Existing editor navigation retains ordinary Back behavior.

The library creates no continuous animation and does not animate a spinner behind open editors. Resume is local navigation, not a fabricated network loading sequence. Accessibility semantics come from real text fields/chips/list tiles; large-text and screen-reader behavior need explicit validation.

Backup review shows plain-language integrity state before replacement. “Content checksums verified” is immediately qualified: it does not prove who created the file and is not encryption. Legacy files receive a separate no-checksum notice. No padlock, verified-identity badge or security score suggests stronger protection.
