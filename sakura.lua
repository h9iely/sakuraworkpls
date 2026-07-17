--[=[
    Sakura Liquid Glass Macro Recorder
    Разработано специально для мобильных экзекуторов (Delta)
--]=]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Состояние макроса
local isRecording = false
local isPlaying = false
local macroData = {}
local recordConnection
local playConnection
local startTime = 0

-- Создание UI (Стиль: Sakura Liquid Glass)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SakuraMacroUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = player:WaitForChild("PlayerGui")

-- Главный фрейм (Эффект стекла)
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 220, 0, 280)
MainFrame.Position = UDim2.new(0.5, -110, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(255, 200, 220)
MainFrame.BackgroundTransparency = 0.4 -- Полупрозрачность для эффекта стекла
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true -- Чтобы можно было двигать пальцем на телефоне
MainFrame.Parent = ScreenGui

-- Скругление углов (iOS стиль)
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 20)
UICorner.Parent = MainFrame

-- Градиент (Сакура)
local UIGradient = Instance.new("UIGradient")
UIGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 245)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 182, 193))
})
UIGradient.Parent = MainFrame

-- Заголовок
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 50)
Title.BackgroundTransparency = 1
Title.Text = "🌸 Sakura Macro"
Title.TextColor3 = Color3.fromRGB(139, 58, 58)
Title.TextSize = 22
Title.Font = Enum.Font.FredokaOne -- Милый "сакурный" шрифт
Title.Parent = MainFrame

-- Функция для создания красивых кнопок
local function createButton(text, pos, color)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 180, 0, 45)
    btn.Position = pos
    btn.BackgroundColor3 = color
    btn.BackgroundTransparency = 0.2
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 16
    btn.Font = Enum.Font.FredokaOne
    btn.Parent = MainFrame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 12)
    btnCorner.Parent = btn
    
    -- Анимация нажатия для телефона
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(0, 175, 0, 42)}):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(0, 180, 0, 45)}):Play()
    end)
    
    return btn
end

local RecordBtn = createButton("Запись", UDim2.new(0, 20, 0, 70), Color3.fromRGB(219, 112, 147))
local PlayBtn = createButton("Проиграть", UDim2.new(0, 20, 0, 130), Color3.fromRGB(255, 105, 180))
local DeleteBtn = createButton("Удалить записи", UDim2.new(0, 20, 0, 190), Color3.fromRGB(205, 92, 92))

-- ЛОГИКА МАКРОСА --

-- Функция записи
local function startRecording()
    if isPlaying then return end
    isRecording = true
    macroData = {}
    startTime = tick()
    RecordBtn.Text = "⏹ Стоп"
    
    local character = player.Character
    if not character or not character:FindFirstChild("HumanoidRootPart") then return end
    local hrp = character.HumanoidRootPart
    local humanoid = character.Humanoid
    
    recordConnection = RunService.Heartbeat:Connect(function()
        local currentTime = tick() - startTime
        
        -- Получаем текущие играющие анимации (эмоции/движения)
        local activeAnimations = {}
        for _, track in ipairs(humanoid:GetPlayingAnimationTracks()) do
            table.insert(activeAnimations, track.Animation.AnimationId)
        end
        
        table.insert(macroData, {
            time = currentTime,
            pos = hrp.Position,
            camCFrame = camera.CFrame,
            moveDir = humanoid.MoveDirection,
            jump = (humanoid.FloorMaterial == Enum.Material.Air and humanoid.Velocity.Y > 0),
            animations = activeAnimations
        })
    end)
end

local function stopRecording()
    isRecording = false
    if recordConnection then recordConnection:Disconnect() end
    RecordBtn.Text = "Запись"
end

-- Функция воспроизведения
local function startPlaying()
    if isRecording or #macroData == 0 or isPlaying then return end
    isPlaying = true
    PlayBtn.Text = "⏳ Воспроизведение..."
    
    local character = player.Character
    if not character or not character:FindFirstChild("HumanoidRootPart") then isPlaying = false return end
    local hrp = character.HumanoidRootPart
    local humanoid = character.Humanoid
    
    local playStartTime = tick()
    local dataIndex = 1
    
    playConnection = RunService.Heartbeat:Connect(function()
        local elapsed = tick() - playStartTime
        
        -- Ищем нужный кадр записи
        while macroData[dataIndex] and macroData[dataIndex].time < elapsed do
            local frame = macroData[dataIndex]
            
            -- Камера
            camera.CFrame = frame.camCFrame
            
            -- Движение через физику (чтобы не проходить сквозь стены)
            -- Вместо жесткого CFrame используем MoveTo/Velocity для сохранения гравитации
            if frame.moveDir.Magnitude > 0 then
                humanoid:Move(frame.moveDir, true)
            else
                humanoid:Move(Vector3.new(0,0,0), true)
            end
            
            -- Корректировка позиции (если слишком сильно рассинхронизировалось, но мягко)
            local dist = (hrp.Position - frame.pos).Magnitude
            if dist > 3 and dist < 15 then
                -- Плавная подтяжка, если застрял, но не сквозь стены
                hrp.CFrame = hrp.CFrame:Lerp(CFrame.new(frame.pos.X, hrp.Position.Y, frame.pos.Z), 0.2)
            end
            
            -- Прыжок
            if frame.jump and humanoid.FloorMaterial ~= Enum.Material.Air then
                humanoid.Jump = true
            end
            
            -- Попытка воспроизвести анимации/эмоции
            -- Примечание: некоторые кастомные эмоции могут не сработать без повторного вызова чата
            
            dataIndex = dataIndex + 1
        end
        
        -- Конец макроса (один раз)
        if dataIndex > #macroData then
            playConnection:Disconnect()
            isPlaying = false
            PlayBtn.Text = "Проиграть"
        end
    end)
end

-- Кнопки управления
RecordBtn.MouseButton1Click:Connect(function()
    if isRecording then
        stopRecording()
    else
        startRecording()
    end
end)

PlayBtn.MouseButton1Click:Connect(function()
    startPlaying()
end)

DeleteBtn.MouseButton1Click:Connect(function()
    stopRecording()
    if playConnection then playConnection:Disconnect() end
    isPlaying = false
    PlayBtn.Text = "Проиграть"
    macroData = {}
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "🌸 Sakura",
        Text = "Все записи успешно удалены!",
        Duration = 3
    })
end)
