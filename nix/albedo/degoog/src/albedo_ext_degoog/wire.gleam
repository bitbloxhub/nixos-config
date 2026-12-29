//// degoog's native `/api/search` JSON API.

import albedo_sdk/web_search
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/option.{None}
import gleam/result
import gleam/string
import gleam/uri

pub fn search_endpoint(base: String) -> String {
  string.remove_suffix(base, "/") <> "/api/search"
}

pub fn search_url(base: String, text: String) -> String {
  string.remove_suffix(base, "/")
  <> "/api/search?"
  <> uri.query_to_string([#("q", text), #("type", "web")])
}

pub fn search_body(text: String, engines: List(String)) -> json.Json {
  json.object([
    #("query", json.string(text)),
    #("type", json.string("web")),
    #("engines", json.array(engines, json.string)),
  ])
}

pub fn answer(
  status: Int,
  body: BitArray,
  limit: Int,
) -> Result(web_search.Answer, String) {
  case status {
    200 ->
      json.parse_bits(body, decode.at(["results"], decode.list(source())))
      |> result.replace_error("degoog returned an unreadable JSON result list")
      |> result.map(fn(sources) {
        web_search.Answer("", web_search.distinct(sources, limit))
      })
    _ -> Error("degoog answered HTTP " <> int.to_string(status))
  }
}

fn source() -> decode.Decoder(web_search.Source) {
  use url <- decode.field("url", decode.string)
  use title <- decode.optional_field(
    "title",
    None,
    decode.optional(decode.string),
  )
  use content <- decode.optional_field(
    "content",
    None,
    decode.optional(decode.string),
  )
  use snippet <- decode.optional_field(
    "snippet",
    None,
    decode.optional(decode.string),
  )
  use published <- decode.optional_field(
    "publishedDate",
    None,
    decode.optional(decode.string),
  )
  decode.success(web_search.Source(
    option.unwrap(title, url),
    url,
    option.unwrap(content, option.unwrap(snippet, "")),
    published,
  ))
}
