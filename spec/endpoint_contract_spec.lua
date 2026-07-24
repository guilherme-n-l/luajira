local cloud = require("jira.cloud")
local t = require("spec.helper")

local unpack = table.unpack

local service_cases = {
  { "Board", "GetAllBoards", { {} }, "GET", "rest/agile/1.0/board" },
  { "Board", "GetBoard", { 1 }, "GET", "rest/agile/1.0/board/1" },
  { "Board", "CreateBoard", { {} }, "POST", "rest/agile/1.0/board" },
  { "Board", "DeleteBoard", { 1 }, "DELETE", "rest/agile/1.0/board/1", "action" },
  { "Board", "GetAllSprints", { 1, {} }, "GET", "rest/agile/1.0/board/1/sprint" },
  {
    "Board",
    "GetBoardConfiguration",
    { 1 },
    "GET",
    "rest/agile/1.0/board/1/configuration",
  },
  { "Component", "Create", { {} }, "POST", "rest/api/3/component" },
  { "Component", "Get", { "1" }, "GET", "rest/api/3/component/1" },
  { "Customer", "Create", { "a@example.com", "A" }, "POST", "rest/servicedeskapi/customer" },
  { "Field", "GetList", {}, "GET", "rest/api/2/field" },
  { "Filter", "GetList", {}, "GET", "rest/api/2/filter" },
  { "Filter", "GetFavouriteList", {}, "GET", "rest/api/2/filter/favourite" },
  { "Filter", "Get", { 1 }, "GET", "rest/api/2/filter/1" },
  { "Filter", "GetMyFilters", { {} }, "GET", "rest/api/3/filter/my" },
  { "Filter", "Search", { {} }, "GET", "rest/api/3/filter/search" },
  { "Group", "Get", { "dev", {} }, "GET", "rest/api/2/group/member" },
  { "Group", "AddUserByGroupName", { "dev", "a" }, "POST", "rest/api/3/group/user" },
  {
    "Group",
    "RemoveUserByGroupName",
    { "dev", "a" },
    "DELETE",
    "rest/api/3/group/user",
    "action",
  },
  { "IssueLinkType", "GetList", {}, "GET", "rest/api/2/issueLinkType" },
  { "IssueLinkType", "Get", { "1" }, "GET", "rest/api/2/issueLinkType/1" },
  { "IssueLinkType", "Create", { {} }, "POST", "rest/api/2/issueLinkType" },
  {
    "IssueLinkType",
    "Update",
    { { id = "1" } },
    "PUT",
    "rest/api/2/issueLinkType/1",
  },
  {
    "IssueLinkType",
    "Delete",
    { "1" },
    "DELETE",
    "rest/api/2/issueLinkType/1",
    "action",
  },
  {
    "Organization",
    "GetAllOrganizations",
    { 0, 50, "" },
    "GET",
    "rest/servicedeskapi/organization",
  },
  {
    "Organization",
    "CreateOrganization",
    { "Acme" },
    "POST",
    "rest/servicedeskapi/organization",
  },
  {
    "Organization",
    "GetOrganization",
    { 1 },
    "GET",
    "rest/servicedeskapi/organization/1",
  },
  {
    "Organization",
    "DeleteOrganization",
    { 1 },
    "DELETE",
    "rest/servicedeskapi/organization/1",
    "action",
  },
  {
    "Organization",
    "GetPropertiesKeys",
    { 1 },
    "GET",
    "rest/servicedeskapi/organization/1/property",
  },
  {
    "Organization",
    "GetProperty",
    { 1, "key" },
    "GET",
    "rest/servicedeskapi/organization/1/property/key",
  },
  {
    "Organization",
    "SetProperty",
    { 1, "key", "value" },
    "PUT",
    "rest/servicedeskapi/organization/1/property/key",
    "action",
  },
  {
    "Organization",
    "DeleteProperty",
    { 1, "key" },
    "DELETE",
    "rest/servicedeskapi/organization/1/property/key",
    "action",
  },
  {
    "Organization",
    "GetUsers",
    { 1, 0, 50 },
    "GET",
    "rest/servicedeskapi/organization/1/user",
  },
  {
    "Organization",
    "AddUsers",
    { 1, { accountIds = { "a" } } },
    "POST",
    "rest/servicedeskapi/organization/1/user",
    "action",
  },
  {
    "Organization",
    "RemoveUsers",
    { 1, { accountIds = { "a" } } },
    "DELETE",
    "rest/servicedeskapi/organization/1/user",
    "action",
  },
  { "PermissionScheme", "GetList", {}, "GET", "rest/api/3/permissionscheme" },
  { "PermissionScheme", "Get", { 1 }, "GET", "rest/api/3/permissionscheme/1" },
  { "Priority", "GetList", {}, "GET", "rest/api/2/priority" },
  { "Project", "GetAll", { {} }, "GET", "rest/api/2/project" },
  { "Project", "Get", { "TEST" }, "GET", "rest/api/2/project/TEST" },
  {
    "Project",
    "GetPermissionScheme",
    { "TEST" },
    "GET",
    "rest/api/2/project/TEST/permissionscheme",
  },
  {
    "Request",
    "Create",
    { "a", {}, { requestFieldValues = {} } },
    "POST",
    "rest/servicedeskapi/request",
  },
  {
    "Request",
    "CreateComment",
    { "TEST-1", {} },
    "POST",
    "rest/servicedeskapi/request/TEST-1/comment",
  },
  { "Resolution", "GetList", {}, "GET", "rest/api/2/resolution" },
  { "Role", "GetList", {}, "GET", "rest/api/3/role" },
  { "Role", "Get", { 1 }, "GET", "rest/api/3/role/1" },
  {
    "ServiceDesk",
    "GetOrganizations",
    { 1, 0, 50, "" },
    "GET",
    "rest/servicedeskapi/servicedesk/1/organization",
  },
  {
    "ServiceDesk",
    "AddOrganization",
    { 1, 2 },
    "POST",
    "rest/servicedeskapi/servicedesk/1/organization",
    "action",
  },
  {
    "ServiceDesk",
    "RemoveOrganization",
    { 1, 2 },
    "DELETE",
    "rest/servicedeskapi/servicedesk/1/organization",
    "action",
  },
  {
    "ServiceDesk",
    "AddCustomers",
    { 1, { "a" } },
    "POST",
    "rest/servicedeskapi/servicedesk/1/customer",
    "action",
  },
  {
    "ServiceDesk",
    "RemoveCustomers",
    { 1, { "a" } },
    "DELETE",
    "rest/servicedeskapi/servicedesk/1/customer",
    "action",
  },
  {
    "ServiceDesk",
    "ListCustomers",
    { 1, {} },
    "GET",
    "rest/servicedeskapi/servicedesk/1/customer",
  },
  {
    "Sprint",
    "MoveIssuesToSprint",
    { 1, { "TEST-1" } },
    "POST",
    "rest/agile/1.0/sprint/1/issue",
    "action",
  },
  {
    "Sprint",
    "GetIssuesForSprint",
    { 1 },
    "GET",
    "rest/agile/1.0/sprint/1/issue",
  },
  { "Sprint", "GetIssue", { "TEST-1", {} }, "GET", "rest/agile/1.0/issue/TEST-1" },
  { "Status", "GetAllStatuses", {}, "GET", "rest/api/2/status" },
  { "StatusCategory", "GetList", {}, "GET", "rest/api/3/statuscategory" },
  { "StatusCategory", "Get", { "done" }, "GET", "rest/api/3/statuscategory/done" },
  { "User", "Get", { "a" }, "GET", "rest/api/2/user" },
  { "User", "GetByAccountID", { "a" }, "GET", "rest/api/2/user" },
  { "User", "Create", { {} }, "POST", "rest/api/2/user" },
  { "User", "Delete", { "a" }, "DELETE", "rest/api/2/user", "action" },
  { "User", "GetGroups", { "a" }, "GET", "rest/api/2/user/groups" },
  { "User", "GetCurrentUser", {}, "GET", "rest/api/3/myself" },
  { "User", "Find", { "Ada" }, "GET", "rest/api/2/user/search" },
  { "Version", "Get", { 1 }, "GET", "rest/api/2/version/1" },
  { "Version", "Create", { {} }, "POST", "rest/api/2/version" },
  { "Version", "Update", { { id = 1 } }, "PUT", "rest/api/2/version/1" },
}

local issue_cases = {
  { "Get", { "TEST-1", {} }, "GET", "rest/api/2/issue/TEST-1" },
  {
    "DownloadAttachment",
    { "1" },
    "GET",
    "rest/api/2/attachment/content/1/",
    "action",
  },
  {
    "PostAttachment",
    { "TEST-1", "bytes", "a.txt" },
    "POST",
    "rest/api/2/issue/TEST-1/attachments",
  },
  { "DeleteAttachment", { "1" }, "DELETE", "rest/api/2/attachment/1", "action" },
  { "DeleteLink", { "1" }, "DELETE", "rest/api/2/issueLink/1", "action" },
  { "GetWorklogs", { "TEST-1", {} }, "GET", "rest/api/2/issue/TEST-1/worklog" },
  { "Create", { {} }, "POST", "rest/api/2/issue" },
  { "Update", { { key = "TEST-1" }, {} }, "PUT", "rest/api/2/issue/TEST-1" },
  { "UpdateIssue", { "TEST-1", {} }, "PUT", "rest/api/2/issue/TEST-1", "action" },
  { "AddComment", { "TEST-1", {} }, "POST", "rest/api/2/issue/TEST-1/comment" },
  {
    "UpdateComment",
    { "TEST-1", { id = "1", body = "x" } },
    "PUT",
    "rest/api/2/issue/TEST-1/comment/1",
  },
  {
    "DeleteComment",
    { "TEST-1", "1" },
    "DELETE",
    "rest/api/2/issue/TEST-1/comment/1",
    "only_error",
  },
  {
    "AddWorklogRecord",
    { "TEST-1", {}, {} },
    "POST",
    "rest/api/2/issue/TEST-1/worklog",
  },
  {
    "UpdateWorklogRecord",
    { "TEST-1", "1", {}, {} },
    "PUT",
    "rest/api/2/issue/TEST-1/worklog/1",
  },
  { "AddLink", { {} }, "POST", "rest/api/2/issueLink", "action" },
  { "Search", { "project=TEST", {} }, "GET", "rest/api/2/search" },
  { "SearchV2JQL", { "project=TEST", {} }, "GET", "rest/api/2/search/jql" },
  { "GetCustomFields", { "TEST-1" }, "GET", "rest/api/2/issue/TEST-1" },
  {
    "GetTransitions",
    { "TEST-1" },
    "GET",
    "rest/api/2/issue/TEST-1/transitions",
  },
  {
    "DoTransition",
    { "TEST-1", "2" },
    "POST",
    "rest/api/2/issue/TEST-1/transitions",
    "action",
  },
  {
    "DoTransitionWithPayload",
    { "TEST-1", {} },
    "POST",
    "rest/api/2/issue/TEST-1/transitions",
    "action",
  },
  { "GetCreateMeta", { {} }, "GET", "rest/api/2/issue/createmeta" },
  {
    "GetEditMeta",
    { { key = "TEST-1" } },
    "GET",
    "rest/api/2/issue/TEST-1/editmeta",
  },
  { "Delete", { "TEST-1" }, "DELETE", "rest/api/2/issue/TEST-1", "action" },
  { "GetWatchers", { "TEST-1" }, "GET", "rest/api/2/issue/TEST-1/watchers" },
  {
    "AddWatcher",
    { "TEST-1", "a" },
    "POST",
    "rest/api/2/issue/TEST-1/watchers",
    "action",
  },
  {
    "RemoveWatcher",
    { "TEST-1", "a" },
    "DELETE",
    "rest/api/2/issue/TEST-1/watchers",
    "action",
  },
  {
    "UpdateAssignee",
    { "TEST-1", {} },
    "PUT",
    "rest/api/2/issue/TEST-1/assignee",
    "action",
  },
  { "GetRemoteLinks", { "TEST-1" }, "GET", "rest/api/2/issue/TEST-1/remotelink" },
  {
    "AddRemoteLink",
    { "TEST-1", {} },
    "POST",
    "rest/api/2/issue/TEST-1/remotelink",
  },
  {
    "UpdateRemoteLink",
    { "TEST-1", 1, {} },
    "PUT",
    "rest/api/2/issue/TEST-1/remotelink/1",
    "action",
  },
}

local function invoke(case, service)
  local ok, first, second, third = pcall(service[case[2]], service, unpack(case[3]))
  t.truthy(ok, case[1] .. "." .. case[2] .. " raised: " .. tostring(first))
  local kind = case[6]
  if kind == "action" then
    t.eq(second, nil, case[1] .. "." .. case[2] .. " returned an error")
  elseif kind == "only_error" then
    t.eq(first, nil, case[1] .. "." .. case[2] .. " returned an error")
  else
    t.eq(third, nil, case[1] .. "." .. case[2] .. " returned an error")
  end
end

t.test("all non-issue cloud service methods emit the reference verb and path", function()
  for _, case in ipairs(service_cases) do
    local requests = {}
    local client = cloud.new_client("https://jira.example.test", function(request)
      requests[#requests + 1] = request
      return { status = 200, payload = {} }
    end)

    invoke(case, client[case[1]])
    t.eq(requests[1].method, case[4], case[1] .. "." .. case[2] .. " method")
    t.eq(requests[1].path, case[5], case[1] .. "." .. case[2] .. " path")
  end
end)

t.test("all issue service methods emit the reference verb and path", function()
  for _, issue_case in ipairs(issue_cases) do
    local case = {
      "Issue",
      issue_case[1],
      issue_case[2],
      issue_case[3],
      issue_case[4],
      issue_case[5],
    }
    local requests = {}
    local client = cloud.new_client("https://jira.example.test", function(request)
      requests[#requests + 1] = request
      return { status = 200, payload = {} }
    end)

    invoke(case, client.Issue)
    t.eq(requests[1].method, case[4], "Issue." .. case[2] .. " method")
    t.eq(requests[1].path, case[5], "Issue." .. case[2] .. " path")
  end
end)

t.test("SearchPages emits the search endpoint", function()
  local requests = {}
  local client = cloud.new_client("https://jira.example.test", function(request)
    requests[#requests + 1] = request
    return {
      status = 200,
      payload = { issues = {}, startAt = 0, maxResults = 50, total = 0 },
    }
  end)

  local err = client.Issue:SearchPages("project=TEST", {}, function() end)
  t.eq(err, nil)
  t.eq(requests[1].method, "GET")
  t.eq(requests[1].path, "rest/api/2/search")
end)
