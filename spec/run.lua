package.path = table.concat({
  "./lua/?.lua",
  "./lua/?/init.lua",
  "./?.lua",
  "./?/init.lua",
  package.path,
}, ";")

require("spec.client_spec")
require("spec.services_spec")
require("spec.api_surface_spec")
require("spec.endpoint_contract_spec")

require("spec.helper").run()
