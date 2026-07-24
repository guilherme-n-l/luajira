local jira = require("jira")
local t = require("spec.helper")

t.test("builds the full BYO HTTP request contract", function()
  local captured
  local client = jira.new_client("https://jira.example.test/root", function(request)
    captured = request
    return {
      status = 200,
      payload = { ok = true },
    }
  end, {
    headers = { ["X-Client"] = "yes" },
    cookies = { session = "abc" },
  })

  local data, response, err = client:request("post", "/rest/api/2/example", {
    query = { account_id = "a+b", active = false },
    headers = { ["X-Request"] = "yes" },
    payload = { hello = "world" },
    context = { trace_id = "trace-1" },
  })

  t.eq(err, nil)
  t.eq(data, { ok = true })
  t.eq(response.status_code, 200)
  t.eq(captured.method, "POST")
  t.eq(captured.path, "rest/api/2/example")
  t.eq(
    captured.url,
    "https://jira.example.test/root/rest/api/2/example?accountId=a%2Bb&active=false"
  )
  t.eq(captured.headers["Content-Type"], "application/json")
  t.eq(captured.headers["X-Client"], "yes")
  t.eq(captured.headers["X-Request"], "yes")
  t.eq(captured.cookies.session, "abc")
  t.eq(captured.body_kind, "json")
  t.eq(captured.response_kind, "json")
  t.eq(captured.payload, { hello = "world" })
  t.eq(captured.context.trace_id, "trace-1")
end)

t.test("uses an injected JSON provider without requiring one", function()
  local captured
  local client = jira.new_client("https://jira.example.test", function(request)
    captured = request
    return {
      status_code = 201,
      body = "json response",
    }
  end, {
    json = {
      encode = function(value)
        return "encoded:" .. value.name
      end,
      decode = function(value)
        return { decoded = value }
      end,
    },
  })

  local data = client:request("POST", "thing", { payload = { name = "test" } })
  t.eq(captured.body, "encoded:test")
  t.eq(captured.payload, { name = "test" })
  t.eq(data, { decoded = "json response" })
end)

t.test("normalizes transport and Jira HTTP errors", function()
  local client = jira.new_client("https://jira.example.test", function()
    return {
      status = 400,
      payload = {
        errorMessages = { "bad request" },
        errors = { summary = "required" },
      },
    }
  end)

  local data, response, err = client:request("GET", "rest/api/2/fail")
  t.eq(data, nil)
  t.eq(response.status_code, 400)
  t.eq(err.kind, "http")
  t.eq(err.status, 400)
  t.truthy(tostring(err):find("bad request", 1, true))
  t.truthy(err:long_error():find("summary", 1, true))
end)

t.test("accepts object transports and catches raised errors", function()
  local engine = {}
  function engine.request(_, request)
    error("engine failure for " .. request.method)
  end

  local client = jira.new_client("https://jira.example.test", engine)
  local _, response, err = client:request("GET", "rest/api/2/project")
  t.eq(response, nil)
  t.eq(err.kind, "transport")
  t.truthy(tostring(err):find("engine failure", 1, true))
end)

t.test("auth decorators operate entirely on the request contract", function()
  local captured
  local transport = jira.auth.basic(function(request)
    captured = request
    return { status = 204 }
  end, "user", "token")
  local client = jira.new_client("https://jira.example.test", transport)

  local _, _, err = client:request("GET", "rest/api/2/myself")
  t.eq(err, nil)
  t.eq(captured.headers.Authorization, "Basic dXNlcjp0b2tlbg==")
end)

t.test("profile constructors accept config tables without mutating options", function()
  local cloud = require("jira.cloud")
  local options = { headers = { ["X-Test"] = "yes" } }
  local function transport()
    return { status = 200, payload = {} }
  end

  local positional = cloud.new_client("https://jira.example.test", transport, options)
  local configured = cloud.new_client({
    base_url = "https://jira.example.test",
    transport = transport,
  })

  t.eq(options.deployment, nil)
  t.eq(positional.deployment, "cloud")
  t.eq(configured.deployment, "cloud")
end)
