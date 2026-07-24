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

local function list(first, ...)
  if type(first) == "table" then
    return first
  end
  if first == nil then
    return {}
  end
  return { first, ... }
end

local function jsm_options(start_at, limit, account_id)
  local query = {
    start = start_at,
    limit = limit,
  }
  if account_id ~= nil and account_id ~= "" then
    query.accountId = account_id
  end
  return query
end

local Customer = class()

function Customer:create(email, display_name)
  return self:_data("POST", "rest/servicedeskapi/customer", nil, {
    email = email,
    displayName = display_name,
  })
end

Customer.Create = Customer.create
M.Customer = Customer

local Organization = class()

function Organization:get_all_organizations(start_at, limit, account_id)
  return self:_data(
    "GET",
    "rest/servicedeskapi/organization",
    jsm_options(start_at, limit, account_id)
  )
end

function Organization:create_organization(name)
  return self:_data("POST", "rest/servicedeskapi/organization", nil, { name = name })
end

function Organization:get_organization(organization_id)
  return self:_data("GET", "rest/servicedeskapi/organization/" .. id(organization_id))
end

function Organization:delete_organization(organization_id)
  return self:_action("DELETE", "rest/servicedeskapi/organization/" .. id(organization_id))
end

function Organization:get_properties_keys(organization_id)
  return self:_data(
    "GET",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/property"
  )
end

function Organization:get_property(organization_id, property_key)
  return self:_data(
    "GET",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/property/" .. id(property_key)
  )
end

function Organization:set_property(organization_id, property_key, value)
  local payload = value ~= nil and { value = value } or nil
  return self:_action(
    "PUT",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/property/" .. id(property_key),
    nil,
    payload
  )
end

function Organization:delete_property(organization_id, property_key)
  return self:_action(
    "DELETE",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/property/" .. id(property_key)
  )
end

function Organization:get_users(organization_id, start_at, limit)
  return self:_data(
    "GET",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/user",
    { start = start_at, limit = limit }
  )
end

function Organization:add_users(organization_id, users)
  return self:_action(
    "POST",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/user",
    nil,
    users
  )
end

function Organization:remove_users(organization_id, users)
  return self:_action(
    "DELETE",
    "rest/servicedeskapi/organization/" .. id(organization_id) .. "/user",
    nil,
    users
  )
end

Organization.GetAllOrganizations = Organization.get_all_organizations
Organization.CreateOrganization = Organization.create_organization
Organization.GetOrganization = Organization.get_organization
Organization.DeleteOrganization = Organization.delete_organization
Organization.GetPropertiesKeys = Organization.get_properties_keys
Organization.GetProperty = Organization.get_property
Organization.SetProperty = Organization.set_property
Organization.DeleteProperty = Organization.delete_property
Organization.GetUsers = Organization.get_users
Organization.AddUsers = Organization.add_users
Organization.RemoveUsers = Organization.remove_users
M.Organization = Organization

local ServiceDesk = class()

function ServiceDesk:get_organizations(service_desk_id, start_at, limit, account_id)
  return self:_data(
    "GET",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/organization",
    jsm_options(start_at, limit, account_id)
  )
end

function ServiceDesk:add_organization(service_desk_id, organization_id)
  return self:_action(
    "POST",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/organization",
    nil,
    { organizationId = organization_id }
  )
end

function ServiceDesk:remove_organization(service_desk_id, organization_id)
  return self:_action(
    "DELETE",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/organization",
    nil,
    { organizationId = organization_id }
  )
end

function ServiceDesk:add_customers(service_desk_id, account_ids, ...)
  return self:_action(
    "POST",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/customer",
    nil,
    { accountIds = list(account_ids, ...) }
  )
end

function ServiceDesk:remove_customers(service_desk_id, account_ids, ...)
  return self:_action(
    "DELETE",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/customer",
    nil,
    { accountIds = list(account_ids, ...) }
  )
end

function ServiceDesk:list_customers(service_desk_id, options)
  return self:_data(
    "GET",
    "rest/servicedeskapi/servicedesk/" .. id(service_desk_id) .. "/customer",
    options,
    nil,
    { headers = { ["X-ExperimentalApi"] = "opt-in" } }
  )
end

ServiceDesk.GetOrganizations = ServiceDesk.get_organizations
ServiceDesk.AddOrganization = ServiceDesk.add_organization
ServiceDesk.RemoveOrganization = ServiceDesk.remove_organization
ServiceDesk.AddCustomers = ServiceDesk.add_customers
ServiceDesk.RemoveCustomers = ServiceDesk.remove_customers
ServiceDesk.ListCustomers = ServiceDesk.list_customers
M.ServiceDesk = ServiceDesk

local Request = class()

local function request_payload(requester, participants, request)
  local payload = util.copy(request)
  local field_values = payload.requestFieldValues
    or payload.request_field_values
    or payload.FieldValues
    or payload.fieldValues

  if type(field_values) == "table" and #field_values > 0 then
    local mapped = {}
    for _, field in ipairs(field_values) do
      local field_id = field.fieldId or field.field_id or field.FieldID
      if field_id ~= nil then
        local field_value = field.value
        if field_value == nil then
          field_value = field.Value
        end
        mapped[field_id] = field_value
      end
    end
    payload.requestFieldValues = mapped
  end

  payload.request_field_values = nil
  payload.FieldValues = nil
  payload.fieldValues = nil
  payload.raiseOnBehalfOf = requester
  payload.requestParticipants = participants
  return payload
end

function Request:create(requester, participants, request)
  return self:_data(
    "POST",
    "rest/servicedeskapi/request",
    nil,
    request_payload(requester, participants, request)
  )
end

function Request:create_comment(issue_id_or_key, comment)
  return self:_data(
    "POST",
    "rest/servicedeskapi/request/" .. id(issue_id_or_key) .. "/comment",
    nil,
    comment
  )
end

Request.Create = Request.create
Request.CreateComment = Request.create_comment
M.Request = Request

return M
