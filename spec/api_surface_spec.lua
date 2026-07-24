local jira = require("jira")
local t = require("spec.helper")

local service_methods = {
  Board = {
    "GetAllBoards",
    "GetBoard",
    "CreateBoard",
    "DeleteBoard",
    "GetAllSprints",
    "GetBoardConfiguration",
  },
  Component = { "Create", "Get" },
  Customer = { "Create" },
  Field = { "GetList" },
  Filter = { "GetList", "GetFavouriteList", "Get", "GetMyFilters", "Search" },
  Group = { "Get", "AddUserByGroupName", "RemoveUserByGroupName", "Add", "Remove" },
  Issue = {
    "Get",
    "DownloadAttachment",
    "PostAttachment",
    "DeleteAttachment",
    "DeleteLink",
    "GetWorklogs",
    "Create",
    "Update",
    "UpdateIssue",
    "AddComment",
    "UpdateComment",
    "DeleteComment",
    "AddWorklogRecord",
    "UpdateWorklogRecord",
    "AddLink",
    "Search",
    "SearchV2JQL",
    "SearchPages",
    "GetCustomFields",
    "GetTransitions",
    "DoTransition",
    "DoTransitionWithPayload",
    "GetCreateMeta",
    "GetEditMeta",
    "Delete",
    "GetWatchers",
    "AddWatcher",
    "RemoveWatcher",
    "UpdateAssignee",
    "GetRemoteLinks",
    "AddRemoteLink",
    "UpdateRemoteLink",
  },
  IssueLinkType = { "GetList", "Get", "Create", "Update", "Delete" },
  Organization = {
    "GetAllOrganizations",
    "CreateOrganization",
    "GetOrganization",
    "DeleteOrganization",
    "GetPropertiesKeys",
    "GetProperty",
    "SetProperty",
    "DeleteProperty",
    "GetUsers",
    "AddUsers",
    "RemoveUsers",
  },
  PermissionScheme = { "GetList", "Get" },
  Priority = { "GetList" },
  Project = { "GetAll", "Get", "GetPermissionScheme" },
  Request = { "Create", "CreateComment" },
  Resolution = { "GetList" },
  Role = { "GetList", "Get" },
  ServiceDesk = {
    "GetOrganizations",
    "AddOrganization",
    "RemoveOrganization",
    "AddCustomers",
    "RemoveCustomers",
    "ListCustomers",
  },
  Sprint = { "MoveIssuesToSprint", "GetIssuesForSprint", "GetIssue" },
  Status = { "GetAllStatuses" },
  StatusCategory = { "GetList", "Get" },
  User = {
    "Get",
    "GetByAccountID",
    "Create",
    "Delete",
    "GetGroups",
    "GetCurrentUser",
    "GetSelf",
    "Find",
  },
  Version = { "Get", "Create", "Update" },
}

t.test("exposes the complete go-jira service method surface", function()
  local client = jira.new_client("https://jira.example.test", function()
    return { status = 200, payload = {} }
  end)

  local count = 0
  for service_name, methods in pairs(service_methods) do
    t.truthy(client[service_name], "missing service " .. service_name)
    for _, method in ipairs(methods) do
      count = count + 1
      t.eq(
        type(client[service_name][method]),
        "function",
        "missing " .. service_name .. "." .. method
      )
    end
  end
  t.eq(count, 102)
end)

t.test("exposes go-jira constants and global helpers", function()
  t.eq(jira.AssigneeAutomatic, "-1")
  t.eq(jira.AssigneeTypeProjectLead, "PROJECT_LEAD")
  t.eq(jira.StatusCategoryComplete, "done")
  t.eq(type(jira.CheckResponse), "function")
  t.eq(type(jira.NewJiraError), "function")
  t.eq(type(jira.InitIssueWithMetaAndFields), "function")
  t.eq(type(jira.WithQueryOptions), "function")
  t.eq(type(jira.WithMaxResults), "function")
end)
