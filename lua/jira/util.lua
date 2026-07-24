local M = {}

local query_names = {
  AccountID = "accountId",
  BoardType = "type",
  Expand = "expand",
  FailFast = "failFast",
  Fields = "fields",
  FieldsByKeys = "fieldsByKeys",
  FilterName = "filterName",
  GroupName = "groupname",
  IncludeFavourites = "includeFavourites",
  IncludeInactiveUsers = "includeInactiveUsers",
  Limit = "limit",
  MaxResults = "maxResults",
  Name = "name",
  NextPageToken = "nextPageToken",
  NotifyUsers = "notifyUsers",
  OrderBy = "orderBy",
  OverrideEditableFlag = "overrideEditableFlag",
  OverrideScreenSecurity = "overrideScreenSecurity",
  ProjectID = "projectId",
  ProjectKeyOrID = "projectKeyOrId",
  ProjectKeys = "projectKeys",
  Properties = "properties",
  Query = "query",
  ReconcileIssues = "reconcileIssues",
  Start = "start",
  StartAt = "startAt",
  StartedAfter = "startedAfter",
  State = "state",
  UpdateHistory = "updateHistory",
  ValidateQuery = "validateQuery",
  account_id = "accountId",
  board_type = "type",
  fail_fast = "failFast",
  fields_by_keys = "fieldsByKeys",
  filter_name = "filterName",
  group_name = "groupname",
  include_favourites = "includeFavourites",
  include_inactive_users = "includeInactiveUsers",
  max_results = "maxResults",
  next_page_token = "nextPageToken",
  notify_users = "notifyUsers",
  order_by = "orderBy",
  override_editable_flag = "overrideEditableFlag",
  override_screen_security = "overrideScreenSecurity",
  project_id = "projectId",
  project_key_or_id = "projectKeyOrId",
  project_keys = "projectKeys",
  reconcile_issues = "reconcileIssues",
  start_at = "startAt",
  started_after = "startedAfter",
  update_history = "updateHistory",
  validate_query = "validateQuery",
}

function M.copy(value)
  local result = {}
  if value then
    for key, item in pairs(value) do
      result[key] = item
    end
  end
  return result
end

function M.merge(...)
  local result = {}
  for index = 1, select("#", ...) do
    local value = select(index, ...)
    if value then
      for key, item in pairs(value) do
        result[key] = item
      end
    end
  end
  return result
end

function M.normalize_query(query)
  local result = {}
  if not query then
    return result
  end

  for key, value in pairs(query) do
    local normalized = query_names[key] or key
    if value ~= nil then
      result[normalized] = value
    end
  end
  return result
end

function M.array_join(value)
  if type(value) ~= "table" then
    return value
  end

  local parts = {}
  for index, item in ipairs(value) do
    parts[index] = tostring(item)
  end
  return table.concat(parts, ",")
end

function M.percent_encode(value)
  return (
    tostring(value):gsub("\n", "\r\n"):gsub("([^%w%-._~])", function(char)
      return string.format("%%%02X", string.byte(char))
    end)
  )
end

local function add_query_part(parts, key, value)
  if value == nil then
    return
  end

  if type(value) == "table" then
    for _, item in ipairs(value) do
      add_query_part(parts, key, item)
    end
    return
  end

  parts[#parts + 1] = M.percent_encode(key) .. "=" .. M.percent_encode(value)
end

function M.encode_query(query)
  local keys = {}
  for key, value in pairs(query or {}) do
    if value ~= nil then
      keys[#keys + 1] = key
    end
  end
  table.sort(keys)

  local parts = {}
  for _, key in ipairs(keys) do
    add_query_part(parts, key, query[key])
  end
  return table.concat(parts, "&")
end

function M.join_url(base_url, path, query)
  local clean_path = tostring(path or ""):gsub("^/+", "")
  local url = base_url .. clean_path
  local encoded = M.encode_query(query)
  if encoded ~= "" then
    url = url .. (url:find("?", 1, true) and "&" or "?") .. encoded
  end
  return url
end

function M.path(value)
  if value == nil then
    error("path value must not be nil", 3)
  end
  return M.percent_encode(value)
end

function M.extract(payload, key, fallback)
  if type(payload) ~= "table" then
    return fallback == nil and payload or fallback
  end
  if payload[key] ~= nil then
    return payload[key]
  end
  return fallback == nil and payload or fallback
end

function M.base64(value)
  local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local bytes = { string.byte(value, 1, #value) }
  local output = {}

  for index = 1, #bytes, 3 do
    local first = bytes[index]
    local second = bytes[index + 1]
    local third = bytes[index + 2]
    local combined = first * 65536 + (second or 0) * 256 + (third or 0)

    output[#output + 1] =
      alphabet:sub(math.floor(combined / 262144) % 64 + 1, math.floor(combined / 262144) % 64 + 1)
    output[#output + 1] =
      alphabet:sub(math.floor(combined / 4096) % 64 + 1, math.floor(combined / 4096) % 64 + 1)
    output[#output + 1] = second
        and alphabet:sub(math.floor(combined / 64) % 64 + 1, math.floor(combined / 64) % 64 + 1)
      or "="
    output[#output + 1] = third and alphabet:sub(combined % 64 + 1, combined % 64 + 1) or "="
  end

  return table.concat(output)
end

return M
