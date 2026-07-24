# luajira

<p align="center">
  <img src="assets/logo.png" alt="luajira logo" width="256">
</p>

`luajira` is a pure Lua port of the `go-jira` Cloud and On-Premise service APIs.
It does not select an HTTP engine and it does not require a JSON library. Instead,
the caller supplies a transport function that receives a complete request contract.

The library supports Lua 5.2 and newer. The flake tests Lua 5.2, 5.3, 5.4, and 5.5.

## Client

```lua
local cloud = require("jira.cloud")

local function transport(request)
  -- Adapt request to any HTTP engine.
  local engine_response, engine_error = my_http_engine(request)
  if not engine_response then
    return nil, engine_error
  end

  return {
    status = engine_response.status,
    headers = engine_response.headers,
    cookies = engine_response.cookies,
    payload = engine_response.decoded_json,
  }
end

local client = cloud.new_client("https://example.atlassian.net", transport)
client:set_basic_auth("user@example.com", "api-token")

local issue, response, err = client.Issue:Get("PROJECT-1", {
  fields = "summary,status",
  expand = "changelog",
})
```

Services and methods have both Go-compatible names (`client.Issue:Get`) and
idiomatic Lua names (`client.issue:get`). Methods that return data use
`data, response, error`. Mutations use `response, error`.

Use `require("jira.onpremise")` for Jira Server or Data Center. The profile selects
the known route and payload differences and adds `client.Authentication` for legacy
session-cookie authentication.

## JSON Provider

A transport can work with the structured `request.payload` and return a structured
`response.payload`, so no JSON provider is required. A provider can instead be
injected into the client:

```lua
local lunajson = require("lunajson")
local jira = require("jira")

local client = jira.new_client("https://jira.example.com", transport, {
  deployment = "cloud",
  json = {
    encode = lunajson.encode,
    decode = lunajson.decode,
  },
})
```

With a provider, JSON requests contain both the Lua `payload` and encoded `body`.
JSON response strings in `response.body` are decoded into `response.payload`.
`lunajson` is only an example; it is not a luajira dependency.

## Transport Contract

The transport is a function or a table with a `request`, `perform`, or `send`
method. It receives:

| Field | Meaning |
| --- | --- |
| `method` | Uppercase HTTP method |
| `url` | Complete URL with an encoded query string |
| `base_url`, `path`, `query` | Separate URL components for engines that need them |
| `headers`, `cookies` | Merged client and per-request values |
| `payload` | Structured JSON value |
| `body` | Encoded JSON or raw body when available |
| `body_kind` | `json`, `multipart`, `raw`, or `none` |
| `multipart` | Array of `{ name, filename, content, content_type }` parts |
| `response_kind` | Expected `json`, `raw`, or `none` response |
| `context`, `metadata` | Opaque caller values passed through unchanged |

The transport returns `response` or `nil, error`. A response must contain numeric
`status` or `status_code`; it may contain `headers`, `cookies`, `payload`, and
`body`. For `response_kind = "raw"`, `body` can be an engine-specific stream. Its
lifetime and cleanup remain the transport caller's responsibility.

HTTP responses outside 2xx become `jira.Error` values while preserving the response.
Classic and token search paging is copied onto the response as both `start_at` /
`StartAt` and the corresponding fields for max results, total, last-page state, and
next-page token.

## Authentication

Authentication can be set on a client:

```lua
client:set_basic_auth(username, password_or_api_token)
client:set_bearer_token(personal_access_token)
client:set_cookie("JSESSIONID", session_id)
```

It can also decorate a transport before client construction:

```lua
local jira = require("jira")
local authenticated = jira.auth.bearer(transport, token)
local client = jira.new_client(base_url, authenticated, {
  deployment = "onpremise",
})
```

`jira.auth.token_provider` supports externally generated JWTs or renewable tokens.
Cryptographic signing stays outside luajira.

## Installation

From the repository:

```sh
luarocks make luajira-0.1.0-1.rockspec
```

There are no Lua runtime dependencies.

## Development

With Nix:

```sh
nix develop
make check
nix flake check path:"$PWD"
```

Named shells are available as `.#lua52`, `.#lua53`, `.#lua54`, and `.#lua55`.
The flake also exposes `test52` through `test55`, `format`, `lint`, `static`,
`coverage`, `rockspec`, and `nix-lint` apps.

Outside Nix, install Lua, StyLua, Luacheck, EmmyLua Check, LuaCov, and LuaRocks,
then use the same `make` targets. The Makefile does not invoke Nix.

See [docs/api.md](docs/api.md) for the ported service surface.
