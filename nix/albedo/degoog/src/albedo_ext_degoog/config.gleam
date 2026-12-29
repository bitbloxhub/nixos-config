//// The endpoint and engine IDs selected for degoog searches.

import albedo_sdk/settings
import gleam/bool
import gleam/dynamic/decode
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import gleam/uri

pub type Config {
  Config(endpoint: Option(String), engines: List(String))
}

pub fn section() -> settings.Section(Config) {
  let endpoint =
    settings.optional_text(
      "endpoint",
      "endpoint",
      "Base URL of your degoog instance.",
    )
  settings.section(
    "degoog",
    "degoog",
    settings.WebSearch,
    [settings.field(endpoint)],
    {
      use endpoint <- settings.value(endpoint)
      use engines <- decode.optional_field(
        "engines",
        [],
        decode.list(decode.string),
      )
      decode.success(Config(endpoint, engines))
    },
    validate,
  )
}

pub fn validate_engines(engines: List(String)) -> Result(Nil, String) {
  use <- bool.guard(
    list.length(engines) > 32
      || list.any(engines, fn(engine) {
      string.trim(engine) == ""
      || list.length(string.to_utf_codepoints(engine)) > 256
    }),
    Error(
      "degoog.engines must be a list of at most 32 nonblank IDs, each no more than 256 Unicode scalar values",
    ),
  )
  Ok(Nil)
}

fn validate(config: Config) -> Result(Config, String) {
  use _ <- result.try(validate_endpoint(config.endpoint))
  use _ <- result.try(validate_engines(config.engines))
  Ok(config)
}

fn validate_endpoint(
  endpoint: Option(String),
) -> Result(Option(String), String) {
  case endpoint {
    None | Some("") -> Ok(None)
    Some(url) ->
      case uri.parse(url) {
        Ok(uri.Uri(
          scheme: Some(scheme),
          host: Some(host),
          userinfo: None,
          query: None,
          fragment: None,
          ..,
        ))
          if host != "" && { scheme == "https" || scheme == "http" }
        -> Ok(endpoint)
        _ ->
          Error(
            "degoog.endpoint must be an HTTP(S) base URL without credentials, query or fragment",
          )
      }
  }
}
