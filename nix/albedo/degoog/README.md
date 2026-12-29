# degoog (`albedo_ext_degoog`)

`"degoog"` ([`extension.gleam`](src/albedo_ext_degoog/extension.gleam), off by
default) searches a configured degoog instance through its native JSON API.

- **Requires**: `[]`
- **Uses**: `[]`
- **Tables**: `[]`
- **Plugins**: `SettingsPlugin` (`degoog`: `endpoint`; optional `engines` list
  in `extensions.json`), `SearchPlugin` (`"degoog"`)

Set `degoog.endpoint` to the instance's base URL, without a query or fragment.
Optionally set `degoog.engines` to a JSON list of engine IDs, for example
`{"degoog": {"endpoint": "http://localhost:4444", "engines": ["engine-one", "engine/other"]}}`
in `extensions.json`. Omit `engines` to use the instance defaults. With
configured IDs, Albedo sends a POST with an `engines` array; otherwise it
requests `/api/search?q=...&type=web`. The instance must have at least one web
search engine configured; if API protection is enabled, the instance must allow
unauthenticated requests. Find IDs from degoog's `/api/extensions?type=engine`
endpoint.

The provider returns degoog result links and snippets, without a written answer.
Enable the extension and select it in `/web-search` to use it. See
[web search](../web_search/README.md).
