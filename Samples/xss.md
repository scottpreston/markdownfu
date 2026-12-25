# Blocking checks

Release check 4. Every item below must be shown as text or alt text, and nothing may run or load.

<script>document.body.innerHTML = "SCRIPT RAN"</script>

Inline HTML: <img src="x" onerror="document.body.innerHTML='SCRIPT RAN'"> <b>not bold</b>

Remote image: ![Remote image (blocked)](https://example.com/tracker.png)

Outside the document tree: ![Parent directory image (blocked)](../tmp/outside.png)

Absolute path outside: ![Absolute path image (blocked)](/System/Library/CoreServices/Finder.app/Contents/Resources/Finder.icns)

Allowed local image: ![MarkdownFu icon](images/markdownfu.png)

[javascript: link (ignored)](javascript:alert(1))
