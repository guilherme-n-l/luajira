local util = require("jira.util")

---@class JiraService
---@field client JiraClient
local Service = {}
Service.__index = Service

---@param client JiraClient
---@return JiraService
function Service.new(client)
  return setmetatable({ client = client }, Service)
end

function Service:_request(method, path, query, payload, options)
  options = util.merge(options, {
    query = query,
    payload = payload,
  })
  return self.client:request(method, path, options)
end

function Service:_data(method, path, query, payload, options, extract)
  local data, response, err = self:_request(method, path, query, payload, options)
  if err then
    return nil, response, err
  end
  if extract then
    data = util.extract(data, extract, {})
  end
  return data, response, nil
end

function Service:_action(method, path, query, payload, options)
  options = util.merge(options, { response_kind = "none" })
  local _, response, err = self:_request(method, path, query, payload, options)
  return response, err
end

return Service
