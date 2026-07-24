---@class JiraError
---@field kind string
---@field message string
---@field status integer?
---@field request table?
---@field response table?
---@field cause any
---@field decode_error any
---@field error_messages string[]?
---@field errors table<string, string>?
local Error = {}
Error.__index = Error

---@param kind string
---@param message string
---@param details table?
---@return JiraError
function Error.new(kind, message, details)
  details = details or {}
  details.kind = kind
  details.message = message
  return setmetatable(details, Error)
end

function Error:long_error()
  local lines = { self.message }
  for _, message in ipairs(self.error_messages or {}) do
    lines[#lines + 1] = " - " .. tostring(message)
  end
  for key, value in pairs(self.errors or {}) do
    lines[#lines + 1] = " - " .. tostring(key) .. " - " .. tostring(value)
  end
  return table.concat(lines, "\n")
end

Error.LongError = Error.long_error

function Error:__tostring()
  if self.error_messages and self.error_messages[1] then
    return tostring(self.error_messages[1]) .. ": " .. self.message
  end
  if self.errors then
    local key, value = next(self.errors)
    if key ~= nil then
      return tostring(key) .. " - " .. tostring(value) .. ": " .. self.message
    end
  end
  return self.message
end

function Error:short_error()
  return tostring(self)
end

Error.Error = Error.short_error

return Error
