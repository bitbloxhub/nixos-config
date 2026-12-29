import albedo_ext_degoog/config
import albedo_ext_degoog/wire
import albedo_property
import albedo_sdk/settings
import albedo_sdk/web_search.{Answer, Source}
import gleam/bit_array
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/uri
import gleeunit
import qcheck

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn query_round_trip_test() -> Nil {
  use #(text, trailing_slash) <- albedo_property.run(
    50,
    qcheck.tuple2(qcheck.string(), qcheck.bool()),
  )
  let base =
    "https://example.org/root"
    <> case trailing_slash {
      True -> "/"
      False -> ""
    }
  let assert Ok(url) = uri.parse(wire.search_url(base, text))
  assert url.path == "/root/api/search"
  let assert Some(parameters) = url.query
  let assert Ok(fields) = uri.parse_query(parameters)
  assert list.contains(fields, #("q", text))
  assert list.contains(fields, #("type", "web"))
}

pub fn result_json_is_normalized_and_limited_test() -> Nil {
  let first = "https://example.org/one"
  let second = "https://example.org/two"
  let body =
    json.object([
      #(
        "results",
        json.preprocessed_array([
          json.object([
            #("url", json.string(first)),
            #("title", json.string("One")),
            #("snippet", json.string("snippet")),
            #("publishedDate", json.string("2026-12-12")),
          ]),
          json.object([#("url", json.string(first))]),
          json.object([
            #("url", json.string(second)),
            #("content", json.string("content fallback")),
          ]),
        ]),
      ),
    ])
    |> json.to_string
    |> bit_array.from_string
  assert wire.answer(200, body, 8)
    == Ok(
      Answer("", [
        Source("One", first, "snippet", Some("2026-12-12")),
        Source(second, second, "content fallback", None),
      ]),
    )
}

pub fn extension_config_decodes_engine_ids_as_a_json_list_test() -> Nil {
  let assert Ok(raw) =
    json.parse(
      "{\"endpoint\":\"http://localhost:4444\",\"engines\":[\"engine-one\",\"engine/other\"]}",
      decode.dynamic,
    )
  let assert Ok(config.Config(endpoint: Some(endpoint), engines: engines)) =
    settings.parse(config.section(), raw)
  assert endpoint == "http://localhost:4444"
  assert engines == ["engine-one", "engine/other"]
  let assert Ok(empty) = json.parse("{}", decode.dynamic)
  assert settings.parse(config.section(), empty) == Ok(config.Config(None, []))
}

pub fn configured_engine_ids_are_validated_test() -> Nil {
  assert config.validate_engines(["engine-one", "engine/other"]) == Ok(Nil)
  assert config.validate_engines(["engine-one", "   "])
    == Error(
      "degoog.engines must be a list of at most 32 nonblank IDs, each no more than 256 Unicode scalar values",
    )
  assert config.validate_engines(list.repeat("engine", 33))
    == Error(
      "degoog.engines must be a list of at most 32 nonblank IDs, each no more than 256 Unicode scalar values",
    )
}

pub fn engine_ids_are_sent_in_native_post_body_test() -> Nil {
  let assert Ok(endpoint) =
    uri.parse(wire.search_endpoint("http://localhost:4444/"))
  assert endpoint.path == "/api/search"
  let body = wire.search_body("tea time", ["engine-one", "engine/other"])
  let decoder = {
    use query <- decode.field("query", decode.string)
    use engines <- decode.field("engines", decode.list(decode.string))
    decode.success(#(query, engines))
  }
  let assert Ok(#(query, engines)) = json.parse(json.to_string(body), decoder)
  assert query == "tea time"
  assert engines == ["engine-one", "engine/other"]
}
