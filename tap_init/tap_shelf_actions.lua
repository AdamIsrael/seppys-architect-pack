-- Scope the shelf actions to actual shelf slot entities.
-- Never replace the global PICKUP action or the inventoryitem component.
local G = GLOBAL

local function get_shelfer(target)
    if target and target:IsValid() and target:HasTag("SHELVES_SLOT") then
        local s = target.components.shelfer
        if s and s.enabled and s.shelf and s.shelf:IsValid() and s.slot then
            return s
        end
    end
end

local pickup = AddAction("SAP_PICKUPSHELF", "Take from shelf", function(act)
    local s = get_shelfer(act.target)
    local inventory = act.doer and act.doer.components.inventory
    local item = s and s:GetGift()
    if not inventory or not item or not item:IsValid() or not item.components.inventoryitem then
        return false
    end
    local pos = s.shelf:GetPosition()
    item = s:GiveGift()
    if not item then return false end
    -- Work with the actual saved entity, not a newly spawned replacement.
    item.Transform:SetPosition(pos:Get())
    if item.components.perishable then
        item.components.perishable:StartPerishing()
    end
    inventory:GiveItem(item, nil, pos)
    return true
end)
pickup.priority = 5
pickup.distance = 2
pickup.mount_valid = true

local store = AddAction("SAP_STORESHELF", "Put on shelf", function(act)
    local s = get_shelfer(act.target)
    local item = act.invobject
    if not s or not item or not item:IsValid() or not item.components.inventoryitem
        or not item.components.inventoryitem:IsHeldBy(act.doer) then
        return false
    end
    return s:AcceptGift(act.doer, item) == true
end)
store.priority = 5
store.distance = 2
store.mount_valid = true

AddComponentAction("SCENE", "shelfer", function(inst, doer, actions, right)
    if not right and inst:HasTag("SHELVES_SLOT") and inst:HasTag("sap_shelf_ready")
        and inst:HasTag("sap_shelf_occupied") and doer.replica.inventory then
        table.insert(actions, pickup)
    end
end)
AddComponentAction("USEITEM", "inventoryitem", function(inst, doer, target, actions, right)
    if not right and target:HasTag("SHELVES_SLOT") and target:HasTag("sap_shelf_ready")
        and not target:HasTag("sap_shelf_occupied") then
        table.insert(actions, store)
    end
end)
for _, sg in ipairs({"wilson", "wilson_client"}) do
    AddStategraphActionHandler(sg, G.ActionHandler(pickup, "give"))
    AddStategraphActionHandler(sg, G.ActionHandler(store, "give"))
end
