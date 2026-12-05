local Dora = require("Dora")

local reason = Dora.GodotNode.getUnsupportedReason()
assert(reason == "", reason)

assert(Dora.Content:exist("project.godot"), "Missing project.godot in the Dora project directory.")
local projectFile = Dora.Content:getFullPath("project.godot")

local width, height = 960, 480
local game = assert(
    Dora.GodotNode(Dora.Path:getPath(projectFile), "", width, height, 3),
    "Could not start Marks of Yongchang. See the Dora log."
)
game:addTo(Dora.Director.ui)

game:schedule(function()
    if game.lastError ~= "" then
        Dora.Log("Error", game.lastError)
        game:removeFromParent()
        return true
    end
    local view = Dora.View.size
    local scale = math.min(view.width / width, view.height / height)
    game.scaleX, game.scaleY = scale, scale
    return false
end)
