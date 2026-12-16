<!-- crew-skill
owner: scribe
stacks: any
-->

# Make published docs accessible

Scope: add alt text, captions and readable structure to published docs. Not in
scope: changing the product UI or claiming a screen-reader pass you did not do.
Owner role: Scribe.

## Inputs

- The changed docs pages and their images, diagrams, tables, code blocks and
  links.
- The docs renderer and any existing accessibility conventions.

## Steps

1. Give every meaningful image/diagram an alt text that says what it conveys,
   not "image" or "diagram"; mark purely decorative images with empty alt text.

2. For audio/video or animated content, add a caption/transcript pointer. For
   complex diagrams, also describe the key relationships in the surrounding
   text.

3. Use one top-level heading per page and do not skip heading levels; give
   tables a header row and avoid layout tables.

4. Replace "click here"/"read more" with descriptive link text; do not use color
   or shape alone to convey meaning.

5. Check the pages mechanically for missing alt text and broken links:

   ```bash
   grep -rnE '!\[[^]]*\]\([^)]*\)' <changed docs> || true
   ./scripts/verify.sh --only docs; echo "exit=$?"
   ```

6. State anything visual you did not view (contrast on a rendered page, screen
   reader order) as not checked.

## Done when

- Every image has alt text or an explicit decorative empty alt; complex diagrams
  have a text description.
- Heading order, table headers and link text are fixed; unviewed aspects are
  named.
- `./scripts/verify.sh --only docs` exits `0`.
