local Error = require("jira.error")
local util = require("jira.util")

---@class JiraJsonProvider
---@field encode fun(value: any): string
---@field decode fun(value: string): any

---@class JiraClient
---@field base_url string
---@field transport function|table
---@field deployment "cloud"|"onpremise"
---@field user_agent string
---@field headers table<string, string>
---@field cookies table<string, any>
---@field json JiraJsonProvider?
---@field _perform fun(request: table): table?, any?
---@field User JiraUserService
---@field Authentication JiraAuthenticationService?
---@field authentication JiraAuthenticationService?
---@field [string] any
local Client = {}
Client.__index = Client

local function transport_function(transport)
  if type(transport) == "function" then
    return transport
  end
  if type(transport) ~= "table" then
    return nil
  end

  for _, name in ipairs({ "request", "perform", "send" }) do
    if type(transport[name]) == "function" then
      return function(request)
        return transport[name](transport, request)
      end
    end
  end
end

local function response_status(response)
  if type(response) ~= "table" then
    return nil
  end
  local status = response.status_code or response.status
  if type(status) == "string" then
    status = tonumber(status:match("%d%d%d"))
  end
  return status
end

local function response_payload(response)
  if response.payload ~= nil then
    return response.payload
  end
  return response.body
end

local function populate_paging(response, payload)
  if type(payload) ~= "table" then
    return
  end
  response.start_at = payload.startAt or payload.start_at
  response.max_results = payload.maxResults or payload.max_results
  response.total = payload.total
  response.is_last = payload.isLast or payload.isLastPage or payload.is_last
  response.next_page_token = payload.nextPageToken or payload.next_page_token

  response.StartAt = response.start_at
  response.MaxResults = response.max_results
  response.Total = response.total
  response.IsLast = response.is_last
  response.NextPageToken = response.next_page_token
end

local function http_error(request, response, status)
  local payload = response_payload(response)
  local error_messages
  local errors
  if type(payload) == "table" then
    error_messages = payload.errorMessages or payload.error_messages
    errors = payload.errors
  end
  return Error.new("http", "request failed with status " .. tostring(status), {
    request = request,
    response = response,
    status = status,
    error_messages = error_messages,
    errors = errors,
  })
end

---@param base_url string|table
---@param transport function|table?
---@param options table?
---@return JiraClient
function Client.new(base_url, transport, options)
  if type(base_url) == "table" and transport == nil then
    options = base_url
    base_url = options.base_url
    transport = options.transport
  else
    options = options or {}
  end

  assert(type(base_url) == "string" and base_url ~= "", "base_url must be a non-empty string")
  local perform = transport_function(transport)
  assert(perform, "transport must be a function or a table with request, perform, or send")

  if base_url:sub(-1) ~= "/" then
    base_url = base_url .. "/"
  end

  local deployment = options.deployment or "cloud"
  assert(
    deployment == "cloud" or deployment == "onpremise",
    "deployment must be 'cloud' or 'onpremise'"
  )
  if options.json ~= nil then
    assert(type(options.json) == "table", "json must be a table with encode and decode functions")
    assert(type(options.json.encode) == "function", "json.encode must be a function")
    assert(type(options.json.decode) == "function", "json.decode must be a function")
  end

  return setmetatable({
    base_url = base_url,
    transport = transport,
    _perform = perform,
    deployment = deployment,
    user_agent = options.user_agent or "luajira/0.1.0",
    headers = util.copy(options.headers),
    cookies = util.copy(options.cookies),
    json = options.json,
  }, Client)
end

function Client:new_request(method, path, options)
  options = options or {}
  local query = util.normalize_query(options.query)
  local headers = util.merge({
    Accept = "application/json",
    ["User-Agent"] = self.user_agent,
  }, self.headers, options.headers)

  if options.body_kind ~= "raw" and not options.multipart and headers["Content-Type"] == nil then
    headers["Content-Type"] = "application/json"
  end
  if options.multipart then
    headers["X-Atlassian-Token"] = headers["X-Atlassian-Token"] or "nocheck"
  end

  local request = {
    method = string.upper(method),
    base_url = self.base_url,
    path = tostring(path or ""):gsub("^/+", ""),
    query = query,
    headers = headers,
    cookies = util.merge(self.cookies, options.cookies),
    payload = options.payload,
    body = options.body,
    body_kind = options.body_kind or (options.payload ~= nil and "json" or "none"),
    multipart = options.multipart,
    response_kind = options.response_kind or "json",
    context = options.context,
    metadata = options.metadata,
  }
  if options.multipart then
    request.body_kind = "multipart"
  elseif options.body ~= nil and options.body_kind == nil then
    request.body_kind = "raw"
  end
  request.url = util.join_url(request.base_url, request.path, query)
  return request
end

function Client:new_raw_request(method, path, body, options)
  options = util.copy(options)
  options.body = body
  options.body_kind = options.body_kind or "raw"
  options.response_kind = options.response_kind or "raw"
  return self:new_request(method, path, options)
end

function Client:new_multipart_request(method, path, parts, options)
  options = util.copy(options)
  options.multipart = parts
  options.body_kind = "multipart"
  return self:new_request(method, path, options)
end

function Client:do_request(request)
  if request.body_kind == "json" and request.body == nil and self.json then
    local encoded, encode_error
    local ok
    ok, encoded = pcall(self.json.encode, request.payload)
    if not ok then
      encode_error = encoded
      return nil,
        Error.new("codec", "JSON encoding failed: " .. tostring(encode_error), {
          request = request,
          cause = encode_error,
        })
    end
    request.body = encoded
  end

  local ok, response, transport_error = pcall(self._perform, request)
  if not ok then
    return nil,
      Error.new("transport", "transport raised an error: " .. tostring(response), {
        request = request,
        cause = response,
      })
  end
  if response == nil then
    return nil,
      Error.new("transport", tostring(transport_error or "transport returned no response"), {
        request = request,
        cause = transport_error,
      })
  end
  if type(response) ~= "table" then
    return nil,
      Error.new("contract", "transport response must be a table", {
        request = request,
        cause = response,
      })
  end

  response.request = response.request or request
  local status = response_status(response)
  if not status then
    return response,
      Error.new("contract", "transport response must include numeric status or status_code", {
        request = request,
        response = response,
      })
  end
  response.status_code = status

  local payload = response_payload(response)
  local decode_error
  if
    response.payload == nil
    and (request.response_kind == "json" or status < 200 or status > 299)
    and type(response.body) == "string"
    and response.body ~= ""
    and self.json
  then
    local decoded
    local decoded_ok
    decoded_ok, decoded = pcall(self.json.decode, response.body)
    if decoded_ok then
      response.payload = decoded
      payload = decoded
    else
      decode_error = decoded
    end
  end

  populate_paging(response, payload)
  if status < 200 or status > 299 then
    local err = http_error(request, response, status)
    err.decode_error = decode_error
    return response, err
  end
  if decode_error then
    return response,
      Error.new("codec", "JSON decoding failed: " .. tostring(decode_error), {
        request = request,
        response = response,
        cause = decode_error,
      })
  end
  return response, nil
end

function Client:request(method, path, options)
  local request = self:new_request(method, path, options)
  local response, err = self:do_request(request)
  if err then
    return nil, response, err
  end
  return response_payload(response), response, nil
end

function Client:set_basic_auth(username, password)
  self.headers.Authorization = "Basic "
    .. util.base64(tostring(username) .. ":" .. tostring(password))
  return self
end

function Client:set_bearer_token(token)
  self.headers.Authorization = "Bearer " .. tostring(token)
  return self
end

function Client:set_cookie(name, value)
  self.cookies[name] = value
  return self
end

function Client:clear_cookie(name)
  self.cookies[name] = nil
  return self
end

function Client:get_transport()
  return self.transport
end

function Client.check_response(response)
  local status = response_status(response)
  if not status then
    return Error.new("contract", "response must include numeric status or status_code", {
      response = response,
    })
  end
  if status < 200 or status > 299 then
    return http_error(response.request, response, status)
  end
  return nil
end

Client.NewRequest = Client.new_request
Client.NewRawRequest = Client.new_raw_request
Client.NewMultiPartRequest = Client.new_multipart_request
Client.Do = Client.do_request
Client.Client = Client.get_transport
Client.CheckResponse = Client.check_response
Client.SetBasicAuth = Client.set_basic_auth
Client.SetBearerToken = Client.set_bearer_token
Client.SetCookie = Client.set_cookie
Client.ClearCookie = Client.clear_cookie

return Client
