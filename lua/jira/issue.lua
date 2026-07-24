local Service = require("jira.service")
local meta = require("jira.meta")
local util = require("jira.util")

---@class JiraIssueService: JiraService
local Issue = {}
Issue.__index = Issue
setmetatable(Issue, { __index = Service })

---@param client JiraClient
---@return JiraIssueService
function Issue.new(client)
  return setmetatable(Service.new(client), Issue)
end

local function id(value)
  return util.path(value)
end

local function table_value(value, ...)
  for index = 1, select("#", ...) do
    local key = select(index, ...)
    if value[key] ~= nil then
      return value[key]
    end
  end
end

local function search_query(jql, options)
  local query = util.merge(options)
  query.jql = jql ~= "" and jql or nil
  query.fields = util.array_join(query.fields or query.Fields)
  query.Fields = nil
  return query
end

function Issue:get(issue_id, options)
  return self:_data("GET", "rest/api/2/issue/" .. id(issue_id), options)
end

function Issue:download_attachment(attachment_id)
  local path
  if self.client.deployment == "cloud" then
    path = "rest/api/2/attachment/content/" .. id(attachment_id) .. "/"
  else
    path = "secure/attachment/" .. id(attachment_id) .. "/"
  end
  local request = self.client:new_request("GET", path, { response_kind = "raw" })
  return self.client:do_request(request)
end

function Issue:post_attachment(issue_id, content, attachment_name, options)
  local request = self.client:new_multipart_request(
    "POST",
    "rest/api/2/issue/" .. id(issue_id) .. "/attachments",
    {
      {
        name = "file",
        filename = attachment_name,
        content = content,
        content_type = options and options.content_type,
      },
    },
    options
  )
  local response, err = self.client:do_request(request)
  if err then
    return nil, response, err
  end
  return response.payload ~= nil and response.payload or response.body, response, nil
end

function Issue:delete_attachment(attachment_id)
  return self:_action("DELETE", "rest/api/2/attachment/" .. id(attachment_id))
end

function Issue:delete_link(link_id)
  return self:_action("DELETE", "rest/api/2/issueLink/" .. id(link_id))
end

function Issue:get_worklogs(issue_id, options)
  return self:_data("GET", "rest/api/2/issue/" .. id(issue_id) .. "/worklog", options)
end

function Issue:create(issue)
  return self:_data("POST", "rest/api/2/issue", nil, issue)
end

function Issue:update(issue, options)
  assert(type(issue) == "table", "issue must be a table")
  local key = table_value(issue, "key", "Key", "id", "ID")
  assert(key ~= nil, "issue.key is required")
  local data, response, err = self:_data("PUT", "rest/api/2/issue/" .. id(key), options, issue)
  if err then
    return nil, response, err
  end
  return data or issue, response, nil
end

function Issue:update_issue(jira_id, data)
  return self:_action("PUT", "rest/api/2/issue/" .. id(jira_id), nil, data)
end

function Issue:add_comment(issue_id, comment)
  return self:_data("POST", "rest/api/2/issue/" .. id(issue_id) .. "/comment", nil, comment)
end

function Issue:update_comment(issue_id, comment)
  assert(type(comment) == "table", "comment must be a table")
  local comment_id = table_value(comment, "id", "ID")
  assert(comment_id ~= nil, "comment.id is required")
  return self:_data(
    "PUT",
    "rest/api/2/issue/" .. id(issue_id) .. "/comment/" .. id(comment_id),
    nil,
    { body = table_value(comment, "body", "Body") }
  )
end

function Issue:delete_comment(issue_id, comment_id)
  local _, err =
    self:_action("DELETE", "rest/api/2/issue/" .. id(issue_id) .. "/comment/" .. id(comment_id))
  return err
end

function Issue:add_worklog_record(issue_id, record, options)
  return self:_data("POST", "rest/api/2/issue/" .. id(issue_id) .. "/worklog", options, record)
end

function Issue:update_worklog_record(issue_id, worklog_id, record, options)
  return self:_data(
    "PUT",
    "rest/api/2/issue/" .. id(issue_id) .. "/worklog/" .. id(worklog_id),
    options,
    record
  )
end

function Issue:add_link(issue_link)
  return self:_action("POST", "rest/api/2/issueLink", nil, issue_link)
end

function Issue:search(jql, options)
  return self:_data("GET", "rest/api/2/search", search_query(jql, options), nil, nil, "issues")
end

function Issue:search_v2_jql(jql, options)
  if self.client.deployment ~= "cloud" then
    return nil, nil, "SearchV2JQL is only available for Jira Cloud"
  end

  options = util.copy(options)
  local properties = options.properties or options.Properties
  local reconcile = options.reconcile_issues or options.ReconcileIssues
  if type(properties) == "table" and #properties > 5 then
    return nil, nil, "search option properties accepts at most five entries"
  end
  if type(reconcile) == "table" and #reconcile > 50 then
    return nil, nil, "search option reconcile_issues accepts at most 50 entries"
  end

  options.properties = util.array_join(properties)
  options.Properties = nil
  options.reconcile_issues = util.array_join(reconcile)
  options.ReconcileIssues = nil
  return self:_data("GET", "rest/api/2/search/jql", search_query(jql, options), nil, nil, "issues")
end

function Issue:search_pages(jql, options, callback)
  assert(type(callback) == "function", "callback must be a function")
  options = util.copy(options)
  local start_at = options.start_at or options.StartAt or 0
  local max_results = options.max_results or options.MaxResults or 50
  if max_results == 0 then
    max_results = 50
  end

  while true do
    options.start_at = start_at
    options.max_results = max_results
    options.StartAt = nil
    options.MaxResults = nil

    local issues, response, err = self:search(jql, options)
    if err then
      return err
    end
    for _, issue in ipairs(issues) do
      local ok, callback_error = callback(issue)
      if ok == false or callback_error ~= nil then
        return callback_error or "search callback stopped pagination"
      end
    end

    local total = response.total or #issues
    local returned = response.max_results or #issues
    if returned == 0 or start_at + returned >= total then
      return nil
    end
    start_at = start_at + returned
  end
end

function Issue:get_custom_fields(issue_id)
  local issue, response, err = self:get(issue_id)
  if err then
    return nil, response, err
  end

  local custom_fields = {}
  for key, value in pairs((type(issue) == "table" and issue.fields) or {}) do
    if tostring(key):find("customfield", 1, true) then
      local custom_value = value
      if type(value) == "table" and value.value ~= nil then
        custom_value = value.value
      end
      custom_fields[key] = custom_value
    end
  end
  return custom_fields, response, nil
end

function Issue:get_transitions(issue_id)
  return self:_data(
    "GET",
    "rest/api/2/issue/" .. id(issue_id) .. "/transitions",
    { expand = "transitions.fields" },
    nil,
    nil,
    "transitions"
  )
end

function Issue:do_transition(ticket_id, transition_id)
  return self:do_transition_with_payload(ticket_id, {
    transition = { id = tostring(transition_id) },
  })
end

function Issue:do_transition_with_payload(ticket_id, payload)
  return self:_action("POST", "rest/api/2/issue/" .. id(ticket_id) .. "/transitions", nil, payload)
end

function Issue:get_create_meta(options)
  local data, response, err = self:_data("GET", "rest/api/2/issue/createmeta", options)
  if err then
    return nil, response, err
  end
  return meta.decorate_create_meta(data), response, nil
end

function Issue:get_edit_meta(issue)
  assert(type(issue) == "table", "issue must be a table")
  local key = table_value(issue, "key", "Key")
  assert(key ~= nil, "issue.key is required")
  return self:_data("GET", "rest/api/2/issue/" .. id(key) .. "/editmeta")
end

function Issue:delete(issue_id)
  return self:_action(
    "DELETE",
    "rest/api/2/issue/" .. id(issue_id),
    nil,
    { deleteSubtasks = "true" }
  )
end

function Issue:get_watchers(issue_id)
  local watchers, response, err =
    self:_data("GET", "rest/api/2/issue/" .. id(issue_id) .. "/watchers")
  if err then
    return nil, response, err
  end

  local records = type(watchers) == "table" and (watchers.watchers or watchers) or {}
  local users = {}
  for _, watcher in ipairs(records) do
    local account_id = watcher.accountId or watcher.account_id
    if account_id then
      local user, user_response, user_error = self.client.User:get(account_id)
      if user_error then
        return nil, user_response, user_error
      end
      users[#users + 1] = user
      response = user_response
    else
      users[#users + 1] = watcher
    end
  end
  return users, response, nil
end

function Issue:add_watcher(issue_id, username)
  return self:_action("POST", "rest/api/2/issue/" .. id(issue_id) .. "/watchers", nil, username)
end

function Issue:remove_watcher(issue_id, username)
  return self:_action("DELETE", "rest/api/2/issue/" .. id(issue_id) .. "/watchers", nil, username)
end

function Issue:update_assignee(issue_id, assignee)
  return self:_action("PUT", "rest/api/2/issue/" .. id(issue_id) .. "/assignee", nil, assignee)
end

function Issue:get_remote_links(issue_id)
  return self:_data("GET", "rest/api/2/issue/" .. id(issue_id) .. "/remotelink")
end

function Issue:add_remote_link(issue_id, remote_link)
  return self:_data("POST", "rest/api/2/issue/" .. id(issue_id) .. "/remotelink", nil, remote_link)
end

function Issue:update_remote_link(issue_id, link_id, remote_link)
  return self:_action(
    "PUT",
    "rest/api/2/issue/" .. id(issue_id) .. "/remotelink/" .. id(link_id),
    nil,
    remote_link
  )
end

Issue.Get = Issue.get
Issue.DownloadAttachment = Issue.download_attachment
Issue.PostAttachment = Issue.post_attachment
Issue.DeleteAttachment = Issue.delete_attachment
Issue.DeleteLink = Issue.delete_link
Issue.GetWorklogs = Issue.get_worklogs
Issue.Create = Issue.create
Issue.Update = Issue.update
Issue.UpdateIssue = Issue.update_issue
Issue.AddComment = Issue.add_comment
Issue.UpdateComment = Issue.update_comment
Issue.DeleteComment = Issue.delete_comment
Issue.AddWorklogRecord = Issue.add_worklog_record
Issue.UpdateWorklogRecord = Issue.update_worklog_record
Issue.AddLink = Issue.add_link
Issue.Search = Issue.search
Issue.SearchV2JQL = Issue.search_v2_jql
Issue.SearchPages = Issue.search_pages
Issue.GetCustomFields = Issue.get_custom_fields
Issue.GetTransitions = Issue.get_transitions
Issue.DoTransition = Issue.do_transition
Issue.DoTransitionWithPayload = Issue.do_transition_with_payload
Issue.GetCreateMeta = Issue.get_create_meta
Issue.GetEditMeta = Issue.get_edit_meta
Issue.Delete = Issue.delete
Issue.GetWatchers = Issue.get_watchers
Issue.AddWatcher = Issue.add_watcher
Issue.RemoveWatcher = Issue.remove_watcher
Issue.UpdateAssignee = Issue.update_assignee
Issue.GetRemoteLinks = Issue.get_remote_links
Issue.AddRemoteLink = Issue.add_remote_link
Issue.UpdateRemoteLink = Issue.update_remote_link

return Issue
