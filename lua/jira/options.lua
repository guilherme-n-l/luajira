local M = {}

local function option(name)
  return function(value)
    return function(options)
      options = options or {}
      options[name] = value
      return options
    end
  end
end

M.with_max_results = option("maxResults")
M.with_start_at = option("startAt")
M.with_active = option("includeActive")
M.with_inactive = option("includeInactive")
M.with_username = option("username")
M.with_account_id = option("accountId")
M.with_property = option("property")

function M.with_query_options(options)
  return options
end

M.WithMaxResults = M.with_max_results
M.WithStartAt = M.with_start_at
M.WithActive = M.with_active
M.WithInactive = M.with_inactive
M.WithUsername = M.with_username
M.WithAccountId = M.with_account_id
M.WithProperty = M.with_property
M.WithQueryOptions = M.with_query_options

return M
