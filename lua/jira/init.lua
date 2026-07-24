local Authentication = require("jira.authentication")
local auth = require("jira.auth")
local Client = require("jira.client")
local Error = require("jira.error")
local Issue = require("jira.issue")
local meta = require("jira.meta")
local option_helpers = require("jira.options")
local resources = require("jira.resources")
local service_desk = require("jira.service_desk")

local jira = {
  AssigneeAutomatic = "-1",
  AssigneeTypeComponentLead = "COMPONENT_LEAD",
  AssigneeTypeProjectDefault = "PROJECT_DEFAULT",
  AssigneeTypeProjectLead = "PROJECT_LEAD",
  AssigneeTypeUnassigned = "UNASSIGNED",
  Client = Client,
  ClientVersion = "0.1.0",
  Error = Error,
  StatusCategoryComplete = "done",
  StatusCategoryInProgress = "indeterminate",
  StatusCategoryToDo = "new",
  StatusCategoryUndefined = "undefined",
  VERSION = "0.1.0",
  auth = auth,
  meta = meta,
  options = option_helpers,
}

local service_types = {
  Board = resources.Board,
  Component = resources.Component,
  Customer = service_desk.Customer,
  Field = resources.Field,
  Filter = resources.Filter,
  Group = resources.Group,
  Issue = Issue,
  IssueLinkType = resources.IssueLinkType,
  Organization = service_desk.Organization,
  PermissionScheme = resources.PermissionScheme,
  Priority = resources.Priority,
  Project = resources.Project,
  Request = service_desk.Request,
  Resolution = resources.Resolution,
  Role = resources.Role,
  ServiceDesk = service_desk.ServiceDesk,
  Sprint = resources.Sprint,
  Status = resources.Status,
  StatusCategory = resources.StatusCategory,
  User = resources.User,
  Version = resources.Version,
}

local lowercase_names = {
  Board = "board",
  Component = "component",
  Customer = "customer",
  Field = "field",
  Filter = "filter",
  Group = "group",
  Issue = "issue",
  IssueLinkType = "issue_link_type",
  Organization = "organization",
  PermissionScheme = "permission_scheme",
  Priority = "priority",
  Project = "project",
  Request = "request_service",
  Resolution = "resolution",
  Role = "role",
  ServiceDesk = "service_desk",
  Sprint = "sprint",
  Status = "status",
  StatusCategory = "status_category",
  User = "user",
  Version = "version",
}

function jira.new_client(base_url, transport, options)
  local client = Client.new(base_url, transport, options)
  for name, service_type in pairs(service_types) do
    local instance = service_type.new(client)
    client[name] = instance
    client[lowercase_names[name]] = instance
  end
  if client.deployment == "onpremise" then
    client.Authentication = Authentication.new(client)
    client.authentication = client.Authentication
  end
  return client
end

jira.NewClient = jira.new_client
rawset(jira, "check_response", Client.check_response)
rawset(jira, "CheckResponse", Client.check_response)
jira.NewJiraError = function(response, cause)
  if response == nil then
    return Error.new("transport", "no response returned: " .. tostring(cause), {
      cause = cause,
    })
  end
  local err = Client.check_response(response)
  if err then
    err.cause = cause
    return err
  end
  return cause
end
jira.Bool = function(value)
  return not not value
end
jira.WithQueryOptions = option_helpers.with_query_options
jira.WithMaxResults = option_helpers.with_max_results
jira.WithStartAt = option_helpers.with_start_at
jira.WithActive = option_helpers.with_active
jira.WithInactive = option_helpers.with_inactive
jira.WithUsername = option_helpers.with_username
jira.WithAccountId = option_helpers.with_account_id
jira.WithProperty = option_helpers.with_property
jira.InitIssueWithMetaAndFields = meta.init_issue_with_meta_and_fields

return jira
