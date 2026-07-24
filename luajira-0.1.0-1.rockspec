package = "luajira"
version = "0.1.0-1"

source = {
  url = "git+https://github.com/guilh/luajira.git",
}

description = {
  summary = "Pure Lua Jira client with a bring-your-own HTTP engine",
  detailed = [[
    Lua port of go-jira's Cloud and On-Premise service APIs. HTTP and JSON
    execution are injected through an explicit request/response contract.
  ]],
  homepage = "https://github.com/guilh/luajira",
  license = "MIT",
}

dependencies = {
  "lua >= 5.2",
}

build = {
  type = "builtin",
  modules = {
    ["jira"] = "lua/jira/init.lua",
    ["jira.auth"] = "lua/jira/auth.lua",
    ["jira.authentication"] = "lua/jira/authentication.lua",
    ["jira.client"] = "lua/jira/client.lua",
    ["jira.cloud"] = "lua/jira/cloud.lua",
    ["jira.error"] = "lua/jira/error.lua",
    ["jira.issue"] = "lua/jira/issue.lua",
    ["jira.meta"] = "lua/jira/meta.lua",
    ["jira.onpremise"] = "lua/jira/onpremise.lua",
    ["jira.options"] = "lua/jira/options.lua",
    ["jira.resources"] = "lua/jira/resources.lua",
    ["jira.service"] = "lua/jira/service.lua",
    ["jira.service_desk"] = "lua/jira/service_desk.lua",
    ["jira.util"] = "lua/jira/util.lua",
  },
}
