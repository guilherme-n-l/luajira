local cloud = require("jira.cloud")
local onpremise = require("jira.onpremise")
local t = require("spec.helper")

local function recording_client(profile, responses)
  local requests = {}
  local index = 0
  local client = profile.new_client("https://jira.example.test/base", function(request)
    requests[#requests + 1] = request
    index = index + 1
    return responses[index] or { status = 200, payload = {} }
  end)
  return client, requests
end

t.test("issue search maps query options and response pagination", function()
  local client, requests = recording_client(cloud, {
    {
      status = 200,
      payload = {
        issues = { { key = "TEST-1" } },
        startAt = 10,
        maxResults = 25,
        total = 100,
      },
    },
  })

  local issues, response, err = client.Issue:Search("project = TEST", {
    StartAt = 10,
    MaxResults = 25,
    Fields = { "summary", "status" },
  })
  t.eq(err, nil)
  t.eq(issues, { { key = "TEST-1" } })
  t.eq(response.StartAt, 10)
  t.eq(response.MaxResults, 25)
  t.eq(response.Total, 100)
  t.eq(requests[1].query.jql, "project = TEST")
  t.eq(requests[1].query.fields, "summary,status")
end)

t.test("search pages walks classic Jira pagination", function()
  local client, requests = recording_client(cloud, {
    {
      status = 200,
      payload = {
        issues = { { key = "A-1" }, { key = "A-2" } },
        startAt = 0,
        maxResults = 2,
        total = 3,
      },
    },
    {
      status = 200,
      payload = {
        issues = { { key = "A-3" } },
        startAt = 2,
        maxResults = 2,
        total = 3,
      },
    },
  })
  local keys = {}
  local err = client.Issue:SearchPages("project=A", { max_results = 2 }, function(issue)
    keys[#keys + 1] = issue.key
  end)

  t.eq(err, nil)
  t.eq(keys, { "A-1", "A-2", "A-3" })
  t.eq(requests[2].query.startAt, 2)
end)

t.test("attachment contracts differ by deployment", function()
  local cloud_client, cloud_requests = recording_client(cloud, {
    { status = 200, body = "cloud bytes" },
  })
  local onprem_client, onprem_requests = recording_client(onpremise, {
    { status = 200, body = "server bytes" },
  })

  local cloud_response = cloud_client.Issue:DownloadAttachment("12/a")
  local onprem_response = onprem_client.Issue:DownloadAttachment("12/a")

  t.eq(cloud_response.body, "cloud bytes")
  t.eq(onprem_response.body, "server bytes")
  t.eq(cloud_requests[1].path, "rest/api/2/attachment/content/12%2Fa/")
  t.eq(onprem_requests[1].path, "secure/attachment/12%2Fa/")
  t.eq(cloud_requests[1].response_kind, "raw")
end)

t.test("attachment upload exposes multipart parts to the engine", function()
  local client, requests = recording_client(cloud, {
    { status = 200, payload = { { id = "10" } } },
  })
  local attachments, _, err = client.Issue:PostAttachment("TEST-1", "bytes", "a.txt", {
    content_type = "text/plain",
  })

  t.eq(err, nil)
  t.eq(attachments, { { id = "10" } })
  t.eq(requests[1].body_kind, "multipart")
  t.eq(requests[1].multipart[1].name, "file")
  t.eq(requests[1].multipart[1].filename, "a.txt")
  t.eq(requests[1].multipart[1].content, "bytes")
  t.eq(requests[1].headers["X-Atlassian-Token"], "nocheck")
end)

t.test("request creation flattens Jira Service Management fields", function()
  local client, requests = recording_client(cloud, {
    { status = 201, payload = { issueKey = "HELP-1" } },
  })
  local request, _, err = client.Request:Create("account-1", { "account-2" }, {
    serviceDeskId = "4",
    requestTypeId = "8",
    requestFieldValues = {
      { fieldId = "summary", value = "Printer" },
      { fieldId = "description", value = "Offline" },
    },
  })

  t.eq(err, nil)
  t.eq(request.issueKey, "HELP-1")
  t.eq(requests[1].payload.requestFieldValues, {
    summary = "Printer",
    description = "Offline",
  })
  t.eq(requests[1].payload.raiseOnBehalfOf, "account-1")
  t.eq(requests[1].payload.requestParticipants, { "account-2" })
end)

t.test("on-prem authentication persists and clears response cookies", function()
  local client, requests = recording_client(onpremise, {
    {
      status = 200,
      payload = { session = { name = "JSESSIONID", value = "abc" } },
      cookies = { JSESSIONID = "abc" },
    },
    { status = 200, payload = { name = "user" } },
    { status = 204 },
  })

  local ok, err = client.Authentication:AcquireSessionCookie("user", "pass")
  t.eq(ok, true)
  t.eq(err, nil)
  t.eq(client.Authentication:Authenticated(), true)
  local session = client.Authentication:GetCurrentUser()
  t.eq(session.name, "user")
  t.eq(requests[2].cookies.JSESSIONID, "abc")
  t.eq(client.Authentication:Logout(), nil)
  t.eq(client.Authentication:Authenticated(), false)
  t.eq(client.cookies.JSESSIONID, nil)
end)

t.test("cloud and on-prem profile the known endpoint variants", function()
  local cloud_client, cloud_requests = recording_client(cloud, {})
  local onprem_client, onprem_requests = recording_client(onpremise, {})

  cloud_client.StatusCategory:GetList()
  cloud_client.Component:Create({ name = "API" })
  cloud_client.Group:AddUserByGroupName("dev", "account")
  onprem_client.StatusCategory:GetList()
  onprem_client.Component:Create({ name = "API" })
  onprem_client.Group:Add("dev", "username")

  t.eq(cloud_requests[1].path, "rest/api/3/statuscategory")
  t.eq(cloud_requests[2].path, "rest/api/3/component")
  t.eq(cloud_requests[3].path, "rest/api/3/group/user")
  t.eq(cloud_requests[3].payload.accountId, "account")
  t.eq(onprem_requests[1].path, "rest/api/2/statuscategory")
  t.eq(onprem_requests[2].path, "rest/api/2/component")
  t.eq(onprem_requests[3].path, "rest/api/2/group/user")
  t.eq(onprem_requests[3].payload.name, "username")
end)

t.test("on-prem retains shared v3 and accountId routes from go-jira", function()
  local client, requests = recording_client(onpremise, {})

  client.User:Get("account/1")
  client.User:Find("Ada")
  client.PermissionScheme:GetList()
  client.Role:Get(10)

  t.eq(requests[1].query.accountId, "account/1")
  t.eq(requests[2].query.query, "Ada")
  t.eq(requests[3].path, "rest/api/3/permissionscheme")
  t.eq(requests[4].path, "rest/api/3/role/10")
end)

t.test("user search accepts go-jira style option tweaks", function()
  local jira = require("jira")
  local client, requests = recording_client(cloud, {})

  client.User:Find("Ada", jira.WithMaxResults(20), jira.WithStartAt(5), jira.WithInactive(true))

  t.eq(requests[1].query.query, "Ada")
  t.eq(requests[1].query.maxResults, 20)
  t.eq(requests[1].query.startAt, 5)
  t.eq(requests[1].query.includeInactive, true)
end)

t.test("create-meta results provide lookup and field construction helpers", function()
  local jira = require("jira")
  local client = recording_client(cloud, {
    {
      status = 200,
      payload = {
        projects = {
          {
            id = "100",
            key = "TEST",
            name = "Test",
            issuetypes = {
              {
                name = "Bug",
                fields = {
                  summary = {
                    name = "Summary",
                    required = true,
                    schema = { type = "string" },
                  },
                  components = {
                    name = "Components",
                    required = false,
                    schema = { type = "array", items = "component" },
                  },
                },
              },
            },
          },
        },
      },
    },
  })

  local create_meta = client.Issue:GetCreateMeta()
  local project = create_meta:GetProjectWithName("test")
  local issue_type = project:GetIssueTypeWithName("BUG")
  local mandatory = issue_type:GetMandatoryFields()
  local complete, complete_error =
    issue_type:CheckCompleteAndAvailable({ Summary = "Broken", Components = "API" })
  local issue, issue_error = jira.InitIssueWithMetaAndFields(project, issue_type, {
    Summary = "Broken",
    Components = "API",
  })

  t.eq(project.key, "TEST")
  t.eq(mandatory, { Summary = "summary" })
  t.eq(complete, true)
  t.eq(complete_error, nil)
  t.eq(issue_error, nil)
  t.eq(issue.fields.summary, "Broken")
  t.eq(issue.fields.components, { { name = "API" } })
end)

t.test("no-content updates return their input records", function()
  local client = recording_client(cloud, {
    { status = 204 },
    { status = 204 },
  })
  local version = { id = "10", name = "1.0" }
  local link_type = { id = "20", name = "Blocks" }

  local updated_version = client.Version:Update(version)
  local updated_link_type = client.IssueLinkType:Update(link_type)

  t.eq(updated_version, version)
  t.eq(updated_link_type, link_type)
end)

t.test("service desk customer operations accept variadic account IDs", function()
  local client, requests = recording_client(cloud, {
    { status = 204 },
    { status = 204 },
  })

  client.ServiceDesk:AddCustomers("1", "a", "b")
  client.ServiceDesk:RemoveCustomers("1", "a", "b")

  t.eq(requests[1].payload, { accountIds = { "a", "b" } })
  t.eq(requests[2].payload, { accountIds = { "a", "b" } })
end)
