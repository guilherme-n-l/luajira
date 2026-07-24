local jira = require("jira")

local cloud = {}

function cloud.new_client(base_url, transport, options)
  if type(base_url) == "table" and transport == nil then
    local config = {}
    for key, value in pairs(base_url) do
      config[key] = value
    end
    config.deployment = "cloud"
    return jira.new_client(config)
  end

  local config = {}
  for key, value in pairs(options or {}) do
    config[key] = value
  end
  config.deployment = "cloud"
  return jira.new_client(base_url, transport, config)
end

cloud.NewClient = cloud.new_client

return cloud
