local util = require("jira.util")

local M = {}

local function perform(transport, request)
  if type(transport) == "function" then
    return transport(request)
  end
  for _, name in ipairs({ "request", "perform", "send" }) do
    if type(transport[name]) == "function" then
      return transport[name](transport, request)
    end
  end
  error("transport must be a function or a table with request, perform, or send")
end

function M.with_headers(transport, headers)
  return function(request)
    request.headers = util.merge(request.headers, headers)
    return perform(transport, request)
  end
end

function M.basic(transport, username, secret)
  local value = util.base64(tostring(username) .. ":" .. tostring(secret))
  return M.with_headers(transport, { Authorization = "Basic " .. value })
end

function M.bearer(transport, token)
  return M.with_headers(transport, { Authorization = "Bearer " .. tostring(token) })
end

function M.cookies(transport, cookies)
  return function(request)
    request.cookies = util.merge(request.cookies, cookies)
    return perform(transport, request)
  end
end

function M.token_provider(transport, provider, scheme)
  assert(type(provider) == "function", "provider must be a function")
  scheme = scheme or "Bearer"
  return function(request)
    local token, err = provider(request)
    if token == nil then
      return nil, err or "token provider returned no token"
    end
    request.headers = util.merge(request.headers, {
      Authorization = scheme .. " " .. tostring(token),
    })
    return perform(transport, request)
  end
end

M.Basic = M.basic
M.Bearer = M.bearer
M.Cookies = M.cookies
M.TokenProvider = M.token_provider
M.PAT = M.bearer
M.JWT = M.token_provider

return M
