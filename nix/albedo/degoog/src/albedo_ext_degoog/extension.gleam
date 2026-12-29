//// Search the native degoog JSON API. No instance is chosen by default.

import albedo_ext_degoog/config
import albedo_ext_degoog/wire
import albedo_http/buffered
import albedo_sdk/extension
import albedo_sdk/http
import albedo_sdk/settings
import albedo_sdk/web_search
import gleam/option
import gleam/result

pub fn extension() -> extension.Extension {
  extension.Extension(
    "degoog",
    "Web search through a configured degoog instance",
    [],
    [
      extension.SettingsPlugin(settings.declaration(config.section())),
      extension.SearchPlugin(web_search.Provider("degoog", "degoog", search)),
    ],
    extension.no_initialise,
    tables: [],
    uses: [],
  )
}

fn search(query: web_search.Query) -> Result(web_search.Answer, String) {
  use configured <- result.try(settings.load_section(config.section()))
  use base <- result.try(option.to_result(
    configured.endpoint,
    "Set degoog.endpoint to your instance's base URL",
  ))
  let engines = configured.engines
  let url = wire.search_url(base, query.text)
  let response = case engines {
    [] ->
      http.get_no_redirect(
        url,
        [#("accept", "application/json")],
        buffered.Timeouts(30_000, 10_000),
      )
    engines ->
      http.post_json(
        wire.search_endpoint(base),
        [],
        wire.search_body(query.text, engines),
        buffered.Timeouts(30_000, 10_000),
      )
  }
  use #(status, body) <- result.try(
    response |> result.replace_error("degoog could not be reached"),
  )
  wire.answer(status, body, query.limit)
}
