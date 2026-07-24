local M = {
  tests = {},
}

local function inspect(value)
  if type(value) == "string" then
    return string.format("%q", value)
  end
  return tostring(value)
end

local function same(left, right, seen)
  if type(left) ~= type(right) then
    return false
  end
  if type(left) ~= "table" then
    return left == right
  end

  seen = seen or {}
  if seen[left] == right then
    return true
  end
  seen[left] = right
  for key, value in pairs(left) do
    if not same(value, right[key], seen) then
      return false
    end
  end
  for key in pairs(right) do
    if left[key] == nil then
      return false
    end
  end
  return true
end

function M.test(name, callback)
  M.tests[#M.tests + 1] = {
    name = name,
    callback = callback,
  }
end

function M.eq(actual, expected, message)
  if not same(actual, expected) then
    error(message or ("expected " .. inspect(expected) .. ", received " .. inspect(actual)), 2)
  end
end

function M.truthy(value, message)
  if not value then
    error(message or "expected a truthy value", 2)
  end
end

function M.run()
  local failures = 0
  for _, case in ipairs(M.tests) do
    local ok, err = pcall(case.callback)
    if ok then
      io.write("ok - ", case.name, "\n")
    else
      failures = failures + 1
      io.stderr:write("not ok - ", case.name, "\n", tostring(err), "\n")
    end
  end
  io.write(string.format("%d tests, %d failures\n", #M.tests, failures))
  if failures > 0 then
    os.exit(1)
  end
end

return M
