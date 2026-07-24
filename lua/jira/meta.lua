local M = {}

local function case_equal(left, right)
  return type(left) == "string"
    and type(right) == "string"
    and string.lower(left) == string.lower(right)
end

local function value(record, ...)
  for index = 1, select("#", ...) do
    local key = select(index, ...)
    if record[key] ~= nil then
      return record[key]
    end
  end
end

function M.get_all_fields(issue_type)
  local result = {}
  for key, field in pairs(value(issue_type, "fields", "Fields") or {}) do
    local name = value(field, "name", "Name")
    if name == nil then
      return nil, "field " .. tostring(key) .. " has no name"
    end
    result[name] = key
  end
  return result, nil
end

function M.get_mandatory_fields(issue_type)
  local result = {}
  for key, field in pairs(value(issue_type, "fields", "Fields") or {}) do
    if value(field, "required", "Required") then
      local name = value(field, "name", "Name")
      if name == nil then
        return nil, "required field " .. tostring(key) .. " has no name"
      end
      result[name] = key
    end
  end
  return result, nil
end

local function sorted_keys(items)
  local keys = {}
  for key in pairs(items) do
    keys[#keys + 1] = key
  end
  table.sort(keys)
  return keys
end

function M.check_complete_and_available(issue_type, config)
  local mandatory, mandatory_error = M.get_mandatory_fields(issue_type)
  if mandatory_error then
    return false, mandatory_error
  end
  assert(mandatory)
  local all, all_error = M.get_all_fields(issue_type)
  if all_error then
    return false, all_error
  end
  assert(all)

  for name in pairs(mandatory) do
    if config[name] == nil then
      return false,
        "required field not found in provided fields; required: " .. table.concat(
          sorted_keys(mandatory),
          ", "
        )
    end
  end
  for name in pairs(config) do
    if all[name] == nil then
      return false,
        "field is not available in Jira; available: " .. table.concat(sorted_keys(all), ", ")
    end
  end
  return true, nil
end

local issue_type_methods = {
  get_all_fields = M.get_all_fields,
  GetAllFields = M.get_all_fields,
  get_mandatory_fields = M.get_mandatory_fields,
  GetMandatoryFields = M.get_mandatory_fields,
  check_complete_and_available = M.check_complete_and_available,
  CheckCompleteAndAvailable = M.check_complete_and_available,
}

function M.get_issue_type_with_name(project, name)
  local issue_types = value(project, "issuetypes", "issueTypes", "IssueTypes") or {}
  for _, issue_type in ipairs(issue_types) do
    if case_equal(value(issue_type, "name", "Name"), name) then
      return issue_type
    end
  end
end

local project_methods = {
  get_issue_type_with_name = M.get_issue_type_with_name,
  GetIssueTypeWithName = M.get_issue_type_with_name,
}

local function find_project(meta, field, search)
  for _, project in ipairs(value(meta, "projects", "Projects") or {}) do
    if case_equal(value(project, field, field:gsub("^%l", string.upper)), search) then
      return project
    end
  end
end

function M.get_project_with_name(meta, name)
  return find_project(meta, "name", name)
end

function M.get_project_with_key(meta, key)
  return find_project(meta, "key", key)
end

local create_meta_methods = {
  get_project_with_key = M.get_project_with_key,
  GetProjectWithKey = M.get_project_with_key,
  get_project_with_name = M.get_project_with_name,
  GetProjectWithName = M.get_project_with_name,
}

function M.decorate_create_meta(meta)
  if type(meta) ~= "table" then
    return meta
  end
  for _, project in ipairs(value(meta, "projects", "Projects") or {}) do
    setmetatable(project, { __index = project_methods })
    for _, issue_type in ipairs(value(project, "issuetypes", "issueTypes", "IssueTypes") or {}) do
      setmetatable(issue_type, { __index = issue_type_methods })
    end
  end
  return setmetatable(meta, { __index = create_meta_methods })
end

function M.init_issue_with_meta_and_fields(project, issue_type, config)
  local all_fields, fields_error = M.get_all_fields(issue_type)
  if fields_error then
    return nil, fields_error
  end
  assert(all_fields)

  local fields = {}
  local definitions = value(issue_type, "fields", "Fields") or {}
  for name, field_value in pairs(config) do
    local jira_key = all_fields[name]
    if jira_key == nil then
      return nil, "key " .. tostring(name) .. " is not found in the list of fields"
    end

    local definition = definitions[jira_key] or {}
    local schema = value(definition, "schema", "Schema") or {}
    local value_type = value(schema, "type", "Type")
    local item_type = value(schema, "items", "Items")

    if value_type == "array" then
      if item_type == "component" then
        fields[jira_key] = { { name = field_value } }
      elseif item_type == "option" then
        fields[jira_key] = { { value = field_value } }
      else
        fields[jira_key] = { field_value }
      end
    elseif value_type == "project" then
      fields[jira_key] = {
        name = value(project, "name", "Name"),
        id = value(project, "id", "Id", "ID"),
      }
    elseif value_type == "priority" or value_type == "user" or value_type == "issuetype" then
      fields[jira_key] = { name = field_value }
    elseif value_type == "option" then
      fields[jira_key] = { value = field_value }
    elseif
      value_type == "string"
      or value_type == "date"
      or value_type == "datetime"
      or value_type == "any"
    then
      fields[jira_key] = field_value
    else
      return nil,
        "unknown issue type encountered: " .. tostring(value_type) .. " for " .. tostring(name)
    end
  end
  return { fields = fields }, nil
end

M.GetProjectWithName = M.get_project_with_name
M.GetProjectWithKey = M.get_project_with_key
M.GetIssueTypeWithName = M.get_issue_type_with_name
M.GetMandatoryFields = M.get_mandatory_fields
M.GetAllFields = M.get_all_fields
M.CheckCompleteAndAvailable = M.check_complete_and_available
M.InitIssueWithMetaAndFields = M.init_issue_with_meta_and_fields

return M
