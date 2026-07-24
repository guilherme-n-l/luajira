local jira = require("jira")

local onpremise = {}

function onpremise.new_client(base_url, transport, options)
  if type(base_url) == "table" and transport == nil then
    local config = {}
    for key, value in pairs(base_url) do
      config[key] = value
    end
    config.deployment = "onpremise"
    return jira.new_client(config)
  end

  local config = {}
  for key, value in pairs(options or {}) do
    config[key] = value
  end
  config.deployment = "onpremise"
  return jira.new_client(base_url, transport, config)
end

onpremise.NewClient = onpremise.new_client

return onpremise
