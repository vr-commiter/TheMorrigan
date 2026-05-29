local truegear = require "truegear"

local hookIds = {}
local resetHook = true

local leftHandItem = nil
local rightHandItem = nil
local motionControllerPawn = nil
local leftHandGrabState = 0
local rightHandGrabState = 0
local isLeftHandInteract = false
local isRightHandInteract = false
local canLeftShoulderTrigger = true
local canRightShoulderTrigger = true

local lastHealth = 0
local gameInstance = nil
local lastMoney = 0
local hasArrow = false

local isPullString = false

local canLeftMeleeHit = true
local canRightMeleeHit = true
-- local leftParryTime = 0
-- local rightParryTime = 0
local isPlayerDeath = false

local inventoryButtonValue = {
    [0] = false,
    [1] = false,
    [2] = false,
    [3] = false,
    [4] = false,
    [5] = false,
    [6] = false,
    [7] = false,
    [8] = false,
    [9] = false,
    [10] = false
}

local handState = 0     --   0: none , 1: grab ,2: release 

function SendMessage(context)
	if context then
		print(context .. "\n")
		return
	end
	print("nil\n")
end

function PlayAngle(event,tmpAngle,tmpVertical)

	local rootObject = truegear.find_effect(event);

	local angle = (tmpAngle - 22.5 > 0) and (tmpAngle - 22.5) or (360 - tmpAngle)
	
    local horCount = math.floor(angle / 45) + 1
	local verCount = (tmpVertical > 0.1) and -4 or (tmpVertical < 0 and 8 or 0)


	for kk, track in pairs(rootObject.tracks) do
        if tostring(track.action_type) == "Shake" then
            for i = 1, #track.index do
                if verCount ~= 0 then
                    track.index[i] = track.index[i] + verCount
                end
                if horCount < 8 then
                    if track.index[i] < 50 then
                        local remainder = track.index[i] % 4
                        if horCount <= remainder then
                            track.index[i] = track.index[i] - horCount
                        elseif horCount <= (remainder + 4) then
                            local num1 = horCount - remainder
                            track.index[i] = track.index[i] - remainder + 99 + num1
                        else
                            track.index[i] = track.index[i] + 2
                        end
                    else
                        local remainder = 3 - (track.index[i] % 4)
                        if horCount <= remainder then
                            track.index[i] = track.index[i] + horCount
                        elseif horCount <= (remainder + 4) then
                            local num1 = horCount - remainder
                            track.index[i] = track.index[i] + remainder - 99 - num1
                        else
                            track.index[i] = track.index[i] - 2
                        end
                    end
                end
            end
            if track.index then
                local filteredIndex = {}
                for _, v in pairs(track.index) do
                    if not (v < 0 or (v > 19 and v < 100) or v > 119) then
                        table.insert(filteredIndex, v)
                    end
                end
                track.index = filteredIndex
            end
        elseif tostring(track.action_type) ==  "Electrical" then
            for i = 1, #track.index do
                if horCount <= 4 then
                    track.index[i] = 0
                else
                    track.index[i] = 100
                end
            end
            if horCount == 1 or horCount == 8 or horCount == 4 or horCount == 5 then
                track.index = {0, 100}
            end
        end
    end
	truegear.play_effect_by_content(rootObject)
end


function getNormalImpulseMagnitude(normalImpulse)
    local x = normalImpulse.X or normalImpulse[1] or 0
    local y = normalImpulse.Y or normalImpulse[2] or 0
    local z = normalImpulse.Z or normalImpulse[3] or 0
    return math.sqrt(x*x + y*y + z*z)
end

function RegisterHooks()


	for k,v in pairs(hookIds) do
		UnregisterHook(k, v.id1, v.id2)
	end
		
	hookIds = {}


    


    
	local funcName = "/Script/Raiders.BaseInteractiveObject:OnComponentHitUE4"
	local hook1, hook2 = RegisterHook(funcName, BaseInteractiveObjectOnComponentHitUE4)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }    
    
	local funcName = "/Script/Raiders.InventoryButton:UpdateInventoryData"
	local hook1, hook2 = RegisterHook(funcName,Pre, InventoryButtonUpdateInventoryData)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }
    
	local funcName = "/Script/Engine.KismetMathLibrary:Multiply_FloatFloat"
	local hook1, hook2 = RegisterHook(funcName,Pre, Multiply_FloatFloat)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }

	local funcName = "/Script/Raiders.BowStringCollision:FireTimelineEnd"
	local hook1, hook2 = RegisterHook(funcName, FireTimelineEnd)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }
    
	local funcName = "/Script/Raiders.MotionControllerPawn:OnEatingVolumeBeginOverlap"
	local hook1, hook2 = RegisterHook(funcName, OnEatingVolumeBeginOverlap)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }

	local funcName = "/Script/Raiders.MotionControllerPawn:TeleportTimelineEnd"
	local hook1, hook2 = RegisterHook(funcName, TeleportTimelineEnd)
	hookIds[funcName] = { id1 = hook1; id2 = hook2 }





end


-- *******************************************************************


function Pre() end

function TeleportTimelineEnd(self)
    SendMessage("--------------------------------")
	SendMessage("Teleport")
    truegear.play_effect_by_uuid("Teleport")
end

function OnEatingVolumeBeginOverlap(self,OverlappedComponent,OtherActor,OtherComp,OtherBodyIndex,bFromSweep,SweepResult)
    if OtherActor:get().DrinkSound:IsValid() then
        SendMessage("--------------------------------")
	    SendMessage("Eat")
        truegear.play_effect_by_uuid("Eat")
	    SendMessage(self:get():GetFullName())
    end
end

function FireTimelineEnd(self)
    if not self:get().OurBow.IsPlayerHeld then
        return
    end 
	SendMessage("--------------------------------")
	SendMessage("FireTimelineEnd")
    isPullString = false
    SendMessage(tostring(hasArrow))
    if hasArrow then
        if self:get().OurBow.LeftHandGrip then
            SendMessage("LeftHandBowShoot")
            truegear.play_effect_by_uuid("LeftHandBowShoot")
        else
            SendMessage("RightHandBowShoot")
            truegear.play_effect_by_uuid("RightHandBowShoot")
        end
    end
    hasArrow = false
end

function Multiply_FloatFloat(self)
    if not motionControllerPawn or not motionControllerPawn:IsValid() or motionControllerPawn == nil then
        motionControllerPawn = FindFirstOf("MotionControllerPawn")
        return
    end  
    if not gameInstance or not gameInstance:IsValid() or gameInstance == nil then
        gameInstance = FindFirstOf("GameInstance")
        return
    end   
    if motionControllerPawn.Health < lastHealth then
        SendMessage("--------------------------------")
        SendMessage("DefaultDamage")
        truegear.play_effect_by_uuid("DefaultDamage")
    end
    lastHealth = motionControllerPawn.Health
    if motionControllerPawn.Health <= 0 then
        if not isPlayerDeath then
            isPlayerDeath = true
            SendMessage("--------------------------------")
            SendMessage("PlayerDeath")
            truegear.play_effect_by_uuid("PlayerDeath")
        end 
        return
    else       
        isPlayerDeath = false
    end
    if motionControllerPawn.LeftHand.GripState ~= leftHandGrabState then
        SendMessage("--------------------------------")
        if motionControllerPawn.LeftHand.GripState == 2 then 
	        SendMessage("LeftHandGrabItem")
            truegear.play_effect_by_uuid("LeftHandGrabItem")
            handState = 1
            hasArrow = false
            SendMessage(motionControllerPawn.LeftHand:GetHeldActor():GetFullName())
        elseif leftHandGrabState == 2 and motionControllerPawn.LeftHand.GripState ~= 2 then 
            SendMessage("LeftHandReleaseItem")
            handState = 2
            hasArrow = false
        end
        leftHandGrabState = motionControllerPawn.LeftHand.GripState
    end
    if not isLeftHandInteract and motionControllerPawn.LeftHand.InteractingActor:IsValid() then
        SendMessage("--------------------------------")
        SendMessage("LeftHandGrabItem2")
        truegear.play_effect_by_uuid("LeftHandGrabItem")
        hasArrow = false
        leftHandItem = motionControllerPawn.LeftHand.InteractingActor:GetFullName()
        SendMessage(motionControllerPawn.LeftHand.InteractingActor:GetFullName())
        if string.find(motionControllerPawn.LeftHand.InteractingActor:GetFullName(),"BowStringCollision") then
            SendMessage("StartPullString")
            isPullString = true
            if motionControllerPawn.LeftHand.InteractingActor.OurBow.CurrentArrow:IsValid() then
                hasArrow = true
            end
        end
        -- SendMessage(tostring(motionControllerPawn.LeftHand.InteractingActor:IsValid()))
    elseif isLeftHandInteract and motionControllerPawn.LeftHand.InteractingActor:IsValid() and leftHandItem ~= motionControllerPawn.LeftHand.InteractingActor:GetFullName() then
        SendMessage("--------------------------------")
        SendMessage("LeftHandGrabItem3")
        truegear.play_effect_by_uuid("LeftHandGrabItem")
        hasArrow = false
        leftHandItem = motionControllerPawn.LeftHand.InteractingActor:GetFullName()
        SendMessage(motionControllerPawn.LeftHand.InteractingActor:GetFullName())
        if string.find(motionControllerPawn.LeftHand.InteractingActor:GetFullName(),"BowStringCollision") then
            SendMessage("StartPullString")
            isPullString = true
            if motionControllerPawn.LeftHand.InteractingActor.OurBow.CurrentArrow:IsValid() then
                hasArrow = true
            end
        end
    end
    isLeftHandInteract = motionControllerPawn.LeftHand.InteractingActor:IsValid()
    if motionControllerPawn.RightHand.GripState ~= rightHandGrabState then
        SendMessage("--------------------------------")
        if motionControllerPawn.RightHand.GripState == 2 then 
	        SendMessage("RightHandGrabItem")
            truegear.play_effect_by_uuid("RightHandGrabItem")
            hasArrow = false
            handState = 1
            SendMessage(motionControllerPawn.RightHand:GetHeldActor():GetFullName())
        elseif rightHandGrabState == 2 and motionControllerPawn.RightHand.GripState ~= 2 then
            SendMessage("RightHandReleaseItem")
            hasArrow = false
            handState = 2
        end
        rightHandGrabState = motionControllerPawn.RightHand.GripState
    end
    if not isRightHandInteract and motionControllerPawn.RightHand.InteractingActor:IsValid() then
        SendMessage("--------------------------------")
        SendMessage("RightHandGrabItem2")
        truegear.play_effect_by_uuid("RightHandGrabItem")
        hasArrow = false
        rightHandItem = motionControllerPawn.RightHand.InteractingActor:GetFullName()
        SendMessage(motionControllerPawn.RightHand.InteractingActor:GetFullName())
        if string.find(motionControllerPawn.RightHand.InteractingActor:GetFullName(),"BowStringCollision") then
            SendMessage("StartPullString")
            isPullString = true
            if motionControllerPawn.RightHand.InteractingActor.OurBow.CurrentArrow:IsValid() then
                hasArrow = true
            end
        end
    elseif isRightHandInteract and motionControllerPawn.RightHand.InteractingActor:IsValid() and rightHandItem ~= motionControllerPawn.RightHand.InteractingActor:GetFullName() then
        SendMessage("--------------------------------")
        SendMessage("RightHandGrabItem3")
        truegear.play_effect_by_uuid("RightHandGrabItem")
        hasArrow = false
        rightHandItem = motionControllerPawn.RightHand.InteractingActor:GetFullName()
        SendMessage(motionControllerPawn.RightHand.InteractingActor:GetFullName())
        if string.find(motionControllerPawn.RightHand.InteractingActor:GetFullName(),"BowStringCollision") then
            SendMessage("StartPullString")
            isPullString = true
            if motionControllerPawn.RightHand.InteractingActor.OurBow.CurrentArrow:IsValid() then
                hasArrow = true
            end
        end
    end
    isRightHandInteract = motionControllerPawn.RightHand.InteractingActor:IsValid()
    if motionControllerPawn.SlotLeft.InteractCuePlayer.bIsActive then
        if canLeftShoulderTrigger then
            if handState == 1 then
                SendMessage("LeftShoulderSlotOutputItem")
                truegear.play_effect_by_uuid("LeftShoulderSlotOutputItem")
            elseif handState == 2 then
                SendMessage("LeftShoulderSlotInputItem")
                truegear.play_effect_by_uuid("LeftShoulderSlotInputItem")
            end
        end        
        canLeftShoulderTrigger = false
    else
        canLeftShoulderTrigger = true
    end
    if motionControllerPawn.SlotRight.InteractCuePlayer.bIsActive then
        if canRightShoulderTrigger then
            if handState == 1 then
                SendMessage("RightShoulderSlotOutputItem")
                truegear.play_effect_by_uuid("RightShoulderSlotOutputItem")
            elseif handState == 2 then
                SendMessage("RightShoulderSlotInputItem")
                truegear.play_effect_by_uuid("RightShoulderSlotInputItem")
            end
        end        
        canRightShoulderTrigger = false
    else
        canRightShoulderTrigger = true
    end
    handState = 0
    if gameInstance.PlayerData.Money > lastMoney then
        SendMessage("--------------------------------")
        SendMessage("GetMoney")
        truegear.play_effect_by_uuid("GetMoney")
    end
    lastMoney = gameInstance.PlayerData.Money
end


function InventoryButtonUpdateInventoryData(self)
    if inventoryButtonValue[self:get().ContainerIndex] ~= self:get().Icon.bVisible then
        if self:get().Icon.bVisible then
	        SendMessage("--------------------------------")
            SendMessage("InventoryUIInputItem")
            truegear.play_effect_by_uuid("InventoryUIInputItem")
        else
	        SendMessage("--------------------------------")
            SendMessage("InventoryUIOutputItem")
            truegear.play_effect_by_uuid("InventoryUIOutputItem")
        end
        inventoryButtonValue[self:get().ContainerIndex] = self:get().Icon.bVisible
        SendMessage(tostring(self:get().ContainerIndex))
        SendMessage(self:get().Icon.StaticMesh:GetFullName())
        SendMessage(self:get():GetFullName())
    end
end

function BaseInteractiveObjectOnComponentHitUE4(self,HitComponent,OtherActor,OtherComp,NormalImpulse,Hit)
    if not self:get().IsPlayerHeld then
        -- if OtherActor:get().IsPlayerHeld and self:get().HitSoundPlayer.bIsActive then
        --     if OtherActor:get().OwnerHand.hand == 0 then
        --         if os.clock() - leftParryTime > 0.1 then
        --             leftParryTime = os.clock()
        --             SendMessage("--------------------------------")
        --             SendMessage("LeftHandWeaponParry")
        --             truegear.play_effect_by_uuid("LeftHandWeaponParry")
        --         end
        --     elseif OtherActor:get().OwnerHand.hand == 1 then
        --         if os.clock() - rightParryTime > 0.1 then
        --             rightParryTime = os.clock()
        --             SendMessage("--------------------------------")
        --             SendMessage("RightHandWeaponParry")
        --             truegear.play_effect_by_uuid("RightHandWeaponParry")
        --         end
        --     end
        -- end
        return
    end
    if self:get().OwnerHand.hand == 0 then
        if self:get().LastHitActor:IsValid() then
            if canLeftMeleeHit then
                canLeftMeleeHit = false
                SendMessage("--------------------------------")
                SendMessage("LeftHandWeaponMeleeHit")
                truegear.play_effect_by_uuid("LeftHandWeaponMeleeHit")
                SendMessage(self:get():GetFullName())
            end
        else
            canLeftMeleeHit = true
        end
    elseif self:get().OwnerHand.hand == 1 then
        if self:get().LastHitActor:IsValid() then
            if canRightMeleeHit then
                canRightMeleeHit = false
                SendMessage("--------------------------------")
                SendMessage("RightHandWeaponMeleeHit")
                truegear.play_effect_by_uuid("RightHandWeaponMeleeHit")
                SendMessage(self:get():GetFullName())
            end
        else
            canRightMeleeHit = true
        end
    end
end

function PullString()
    if isPullString then
        SendMessage("--------------------------------")
	    SendMessage("PullString")
        truegear.play_effect_by_uuid("PullString")
    end
end

truegear.init("985260", "The Morrigan")

function CheckPlayerSpawned()
	RegisterHook("/Script/Engine.PlayerController:ClientRestart", function()
		if resetHook then
			local ran, errorMsg = pcall(RegisterHooks)
			if ran then
				SendMessage("--------------------------------")
				SendMessage("HeartBeat")
				truegear.play_effect_by_uuid("HeartBeat")
				resetHook = false
			else
				print(errorMsg)
			end
		end		
	end)
end

SendMessage("TrueGear Mod is Loaded");
CheckPlayerSpawned()

LoopAsync(100, PullString)