local Service = require("jira.service")

---@class JiraAuthenticationService: JiraService
---@field auth_type "session"|"basic"?
---@field session table?
---@field session_cookie_names table<string, boolean>
---@field username string?
local Authentication = {}
Authentication.__index = Authentication
setmetatable(Authentication, { __index = Service })

---@param client JiraClient
---@return JiraAuthenticationService
function Authentication.new(client)
  return setmetatable({
    client = client,
    auth_type = nil,
    session = nil,
    session_cookie_names = {},
  }, Authentication)
end

local function store_response_cookies(service, cookies)
  if type(cookies) ~= "table" then
    return
  end

  for key, cookie in pairs(cookies) do
    local name
    local value
    if type(cookie) == "table" then
      name = cookie.name or cookie.Name
      value = cookie.value or cookie.Value
    elseif type(key) == "string" then
      name = key
      value = cookie
    end
    if name and value ~= nil then
      service.client:set_cookie(name, value)
      service.session_cookie_names[name] = true
    end
  end
end

function Authentication:acquire_session_cookie(username, password)
  local session, response, err = self:_data("POST", "rest/auth/1/session", nil, {
    username = username,
    password = password,
  })
  if err then
    return false, err
  end
  if response.status_code ~= 200 then
    return false, "session authentication expected status 200"
  end

  self.session = session
  self.auth_type = "session"
  store_response_cookies(self, response.cookies)
  return true, nil
end

function Authentication:set_basic_auth(username, password)
  self.client:set_basic_auth(username, password)
  self.auth_type = "basic"
  self.username = username
end

function Authentication:authenticated()
  if self.auth_type == "session" then
    return self.session ~= nil
  end
  return self.auth_type == "basic" and self.username ~= nil and self.username ~= ""
end

function Authentication:logout()
  if self.auth_type ~= "session" or self.session == nil then
    return "no user is authenticated"
  end

  local response, err = self:_action("DELETE", "rest/auth/1/session")
  if err then
    return err
  end
  if response.status_code ~= 204 then
    return "logout expected status 204"
  end

  for name in pairs(self.session_cookie_names) do
    self.client:clear_cookie(name)
  end
  self.session_cookie_names = {}
  self.session = nil
  self.auth_type = nil
  return nil
end

function Authentication:get_current_user()
  if self.auth_type ~= "session" or self.session == nil then
    return nil, "no user is authenticated yet"
  end
  local session, _, err = self:_data("GET", "rest/auth/1/session")
  return session, err
end

Authentication.AcquireSessionCookie = Authentication.acquire_session_cookie
Authentication.SetBasicAuth = Authentication.set_basic_auth
Authentication.Authenticated = Authentication.authenticated
Authentication.Logout = Authentication.logout
Authentication.GetCurrentUser = Authentication.get_current_user

return Authentication
