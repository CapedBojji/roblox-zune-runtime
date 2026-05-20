--!nonstrict
require("./classes/init")

local Registry = require("./services/registry")

require("./services/run_service").register(Registry)
require("./services/workspace").register(Registry)
require("./services/players").register(Registry)
require("./services/misc").register(Registry)
require("./services/input").register(Registry)

return Registry
