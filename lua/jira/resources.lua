local Service = require("jira.service")
local util = require("jira.util")

local M = {}

local function class()
  local result = {}
  result.__index = result
  setmetatable(result, { __index = Service })
  function result.new(client)
    return setmetatable(Service.new(client), result)
  end
  return result
end

local function id(value)
  return util.path(value)
end

local Board = class()

function Board:get_all_boards(options)
  return self:_data("GET", "rest/agile/1.0/board", options)
end

function Board:get_board(board_id)
  return self:_data("GET", "rest/agile/1.0/board/" .. id(board_id))
end

function Board:create_board(board)
  return self:_data("POST", "rest/agile/1.0/board", nil, board)
end

function Board:delete_board(board_id)
  return self:_action("DELETE", "rest/agile/1.0/board/" .. id(board_id))
end

function Board:get_all_sprints(board_id, options)
  return self:_data("GET", "rest/agile/1.0/board/" .. id(board_id) .. "/sprint", options)
end

function Board:get_board_configuration(board_id)
  return self:_data("GET", "rest/agile/1.0/board/" .. id(board_id) .. "/configuration")
end

Board.GetAllBoards = Board.get_all_boards
Board.GetBoard = Board.get_board
Board.CreateBoard = Board.create_board
Board.DeleteBoard = Board.delete_board
Board.GetAllSprints = Board.get_all_sprints
Board.GetBoardConfiguration = Board.get_board_configuration
M.Board = Board

local Component = class()

function Component:create(options)
  local version = self.client.deployment == "cloud" and "3" or "2"
  return self:_data("POST", "rest/api/" .. version .. "/component", nil, options)
end

function Component:get(component_id)
  if self.client.deployment ~= "cloud" then
    return nil, nil, "Component.Get is only available for Jira Cloud"
  end
  local version = self.client.deployment == "cloud" and "3" or "2"
  return self:_data("GET", "rest/api/" .. version .. "/component/" .. id(component_id))
end

Component.Create = Component.create
Component.Get = Component.get
M.Component = Component

local Field = class()

function Field:get_list()
  return self:_data("GET", "rest/api/2/field")
end

Field.GetList = Field.get_list
M.Field = Field

local Filter = class()

function Filter:get_list()
  return self:_data("GET", "rest/api/2/filter")
end

function Filter:get_favourite_list()
  return self:_data("GET", "rest/api/2/filter/favourite")
end

function Filter:get(filter_id)
  return self:_data("GET", "rest/api/2/filter/" .. id(filter_id))
end

function Filter:get_my_filters(options)
  return self:_data("GET", "rest/api/3/filter/my", options)
end

function Filter:search(options)
  return self:_data("GET", "rest/api/3/filter/search", options)
end

Filter.GetList = Filter.get_list
Filter.GetFavouriteList = Filter.get_favourite_list
Filter.Get = Filter.get
Filter.GetMyFilters = Filter.get_my_filters
Filter.Search = Filter.search
M.Filter = Filter

local Group = class()

function Group:get(name, options)
  local query = util.merge(options, { groupname = name })
  return self:_data("GET", "rest/api/2/group/member", query, nil, nil, "values")
end

function Group:add_user_by_group_name(group_name, account_id)
  if self.client.deployment ~= "cloud" then
    return nil, nil, "Group.AddUserByGroupName is only available for Jira Cloud"
  end
  return self:_data(
    "POST",
    "rest/api/3/group/user",
    { groupname = group_name },
    { accountId = account_id }
  )
end

function Group:remove_user_by_group_name(group_name, account_id)
  if self.client.deployment ~= "cloud" then
    return nil, "Group.RemoveUserByGroupName is only available for Jira Cloud"
  end
  return self:_action("DELETE", "rest/api/3/group/user", {
    groupname = group_name,
    accountId = account_id,
  })
end

function Group:add(group_name, username)
  if self.client.deployment ~= "onpremise" then
    return nil, nil, "Group.Add is only available for Jira On-Premise"
  end
  return self:_data(
    "POST",
    "rest/api/2/group/user",
    { groupname = group_name },
    { name = username }
  )
end

function Group:remove(group_name, username)
  if self.client.deployment ~= "onpremise" then
    return nil, "Group.Remove is only available for Jira On-Premise"
  end
  return self:_action("DELETE", "rest/api/2/group/user", {
    groupname = group_name,
    username = username,
  })
end

Group.Get = Group.get
Group.AddUserByGroupName = Group.add_user_by_group_name
Group.RemoveUserByGroupName = Group.remove_user_by_group_name
Group.Add = Group.add
Group.Remove = Group.remove
M.Group = Group

local IssueLinkType = class()

function IssueLinkType:get_list()
  return self:_data("GET", "rest/api/2/issueLinkType", nil, nil, nil, "issueLinkTypes")
end

function IssueLinkType:get(link_type_id)
  return self:_data("GET", "rest/api/2/issueLinkType/" .. id(link_type_id))
end

function IssueLinkType:create(link_type)
  return self:_data("POST", "rest/api/2/issueLinkType", nil, link_type)
end

function IssueLinkType:update(link_type)
  assert(type(link_type) == "table" and (link_type.id or link_type.ID), "link_type.id is required")
  local data, response, err = self:_data(
    "PUT",
    "rest/api/2/issueLinkType/" .. id(link_type.id or link_type.ID),
    nil,
    link_type
  )
  if err then
    return nil, response, err
  end
  return data or link_type, response, nil
end

function IssueLinkType:delete(link_type_id)
  return self:_action("DELETE", "rest/api/2/issueLinkType/" .. id(link_type_id))
end

IssueLinkType.GetList = IssueLinkType.get_list
IssueLinkType.Get = IssueLinkType.get
IssueLinkType.Create = IssueLinkType.create
IssueLinkType.Update = IssueLinkType.update
IssueLinkType.Delete = IssueLinkType.delete
M.IssueLinkType = IssueLinkType

local PermissionScheme = class()

function PermissionScheme:get_list()
  return self:_data("GET", "rest/api/3/permissionscheme")
end

function PermissionScheme:get(scheme_id)
  return self:_data("GET", "rest/api/3/permissionscheme/" .. id(scheme_id))
end

PermissionScheme.GetList = PermissionScheme.get_list
PermissionScheme.Get = PermissionScheme.get
M.PermissionScheme = PermissionScheme

local Priority = class()

function Priority:get_list()
  return self:_data("GET", "rest/api/2/priority")
end

Priority.GetList = Priority.get_list
M.Priority = Priority

local Project = class()

function Project:get_all(options)
  return self:_data("GET", "rest/api/2/project", options)
end

function Project:get(project_id)
  return self:_data("GET", "rest/api/2/project/" .. id(project_id))
end

function Project:get_permission_scheme(project_id)
  return self:_data("GET", "rest/api/2/project/" .. id(project_id) .. "/permissionscheme")
end

Project.GetAll = Project.get_all
Project.Get = Project.get
Project.GetPermissionScheme = Project.get_permission_scheme
M.Project = Project

local Resolution = class()

function Resolution:get_list()
  return self:_data("GET", "rest/api/2/resolution")
end

Resolution.GetList = Resolution.get_list
M.Resolution = Resolution

local Role = class()

function Role:get_list()
  return self:_data("GET", "rest/api/3/role")
end

function Role:get(role_id)
  return self:_data("GET", "rest/api/3/role/" .. id(role_id))
end

Role.GetList = Role.get_list
Role.Get = Role.get
M.Role = Role

local Sprint = class()

function Sprint:move_issues_to_sprint(sprint_id, issue_ids)
  return self:_action(
    "POST",
    "rest/agile/1.0/sprint/" .. id(sprint_id) .. "/issue",
    nil,
    { issues = issue_ids }
  )
end

function Sprint:get_issues_for_sprint(sprint_id)
  return self:_data(
    "GET",
    "rest/agile/1.0/sprint/" .. id(sprint_id) .. "/issue",
    nil,
    nil,
    nil,
    "issues"
  )
end

function Sprint:get_issue(issue_id, options)
  return self:_data("GET", "rest/agile/1.0/issue/" .. id(issue_id), options)
end

Sprint.MoveIssuesToSprint = Sprint.move_issues_to_sprint
Sprint.GetIssuesForSprint = Sprint.get_issues_for_sprint
Sprint.GetIssue = Sprint.get_issue
M.Sprint = Sprint

local Status = class()

function Status:get_all_statuses()
  return self:_data("GET", "rest/api/2/status")
end

Status.GetAllStatuses = Status.get_all_statuses
M.Status = Status

local StatusCategory = class()

function StatusCategory:get_list()
  local version = self.client.deployment == "cloud" and "3" or "2"
  return self:_data("GET", "rest/api/" .. version .. "/statuscategory")
end

function StatusCategory:get(status_category_id)
  assert(
    status_category_id ~= nil and tostring(status_category_id) ~= "",
    "status_category_id is required"
  )
  local version = self.client.deployment == "cloud" and "3" or "2"
  return self:_data("GET", "rest/api/" .. version .. "/statuscategory/" .. id(status_category_id))
end

StatusCategory.GetList = StatusCategory.get_list
StatusCategory.Get = StatusCategory.get
M.StatusCategory = StatusCategory

---@class JiraUserService: JiraService
local User = class()

local function user_query(_, account_id)
  return { accountId = account_id }
end

function User:get(account_id)
  return self:_data("GET", "rest/api/2/user", user_query(self.client, account_id))
end

function User:get_by_account_id(account_id)
  return self:get(account_id)
end

function User:create(user)
  return self:_data("POST", "rest/api/2/user", nil, user)
end

function User:delete(account_id)
  return self:_action("DELETE", "rest/api/2/user", user_query(self.client, account_id))
end

function User:get_groups(account_id)
  return self:_data("GET", "rest/api/2/user/groups", user_query(self.client, account_id))
end

function User:get_current_user()
  if self.client.deployment ~= "cloud" then
    return nil, nil, "User.GetCurrentUser is only available for Jira Cloud"
  end
  return self:_data("GET", "rest/api/3/myself")
end

function User:get_self()
  if self.client.deployment ~= "onpremise" then
    return nil, nil, "User.GetSelf is only available for Jira On-Premise"
  end
  return self:_data("GET", "rest/api/2/myself")
end

function User:find(property, options, ...)
  local query = {}
  local tweaks = { ... }
  if type(options) == "function" then
    table.insert(tweaks, 1, options)
  elseif type(options) == "table" then
    query = util.copy(options)
  end
  for _, tweak in ipairs(tweaks) do
    local tweaked = tweak(query)
    if type(tweaked) == "table" then
      query = tweaked
    end
  end
  query.query = property
  return self:_data("GET", "rest/api/2/user/search", query)
end

User.Get = User.get
User.GetByAccountID = User.get_by_account_id
User.Create = User.create
User.Delete = User.delete
User.GetGroups = User.get_groups
User.GetCurrentUser = User.get_current_user
User.GetSelf = User.get_self
User.Find = User.find
M.User = User

local Version = class()

function Version:get(version_id)
  return self:_data("GET", "rest/api/2/version/" .. id(version_id))
end

function Version:create(version)
  return self:_data("POST", "rest/api/2/version", nil, version)
end

function Version:update(version)
  assert(type(version) == "table" and (version.id or version.ID), "version.id is required")
  local data, response, err =
    self:_data("PUT", "rest/api/2/version/" .. id(version.id or version.ID), nil, version)
  if err then
    return nil, response, err
  end
  return data or version, response, nil
end

Version.Get = Version.get
Version.Create = Version.create
Version.Update = Version.update
M.Version = Version

return M
