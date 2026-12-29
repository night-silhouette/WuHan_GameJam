extends Node2D
@onready var grid_container: GridContainer = $GridContainer

var Size:int:
	set(value):
		Size=value
		SizeChange(Size)
		
var FieldActiveList:Array[FieldPerform]


	
func _process(delta: float) -> void:
	if GameData.F.currentSize!=Size:
		Size=GameData.F.currentSize
	for f in FieldActiveList:
		if GameData.F.GetPlot(f.x,f.y).Level!=f.level:
			f.level=GameData.F.GetPlot(f.x,f.y).Level
		if f.cropId!=GameData.F.GetPlot(f.x,f.y).CropId:
			f.cropId=GameData.F.GetPlot(f.x,f.y).CropId
	
func SizeChange(s:int)->void:
	var tempList:Array[FieldPerform]=[]
	var children=grid_container.get_children()
	for child in children:
		child.visible=true
	var i=0
	for child in children:
		i+=1
		if i>s*s:
			child.visible=false
			continue
		tempList.append(child)
		
	grid_container.columns=s
	FieldActiveList=tempList
	
	var j=0
	for f in FieldActiveList:
		f.x=j%s
		f.y=j/s
		j+=1
	
	for f in FieldActiveList:
		var crop := GameData.F.GetPlot(f.x, f.y)
		f.cropId = crop.CropId
		f.level = crop.Level

func RangeOp(Obj:Vector2,size:int)->Array[Vector2]:
	var ex:int
	var res:Array[Vector2]=[]
	var s:=GameData.F.currentSize
	if size%2==1:
		ex=(size-1)/2
		
		for i in range(-ex,ex+1):
			for j in range(-ex,ex+1):
				if i+Obj.x<0||i+Obj.x>Size:
					continue
				if j+Obj.y<0||j+Obj.y>Size:
					continue
				if i==0&&j==0:
					continue
				res.push_back(Vector2(i+Obj.x,j+Obj.y))
		return res
	else:
		ex=size/2
		
		for i in range(0-ex+1,ex+1):
			for j in range(0-ex+1,ex+1):
				if i+Obj.x<0||i+Obj.x>Size:
					continue
				if j+Obj.y<0||j+Obj.y>Size:
					continue
				if i==0&&j==0:
					continue
				res.push_back(Vector2(i+Obj.x,j+Obj.y))
		return res
	
var _harvest_running := false
var _water_running := false

func _auto_harvest() -> void:
	if _harvest_running:
		return
	_harvest_running = true
	while is_inside_tree():
		await get_tree().create_timer(3.0, false).timeout
		if not can_process():
			continue
		for c: FieldPerform in FieldActiveList:
			c.sickle()

func _auto_water() -> void:
	if _water_running:
		return
	_water_running = true
	while is_inside_tree():
		await get_tree().create_timer(3.0, false).timeout
		if not can_process():
			continue
		for c: FieldPerform in FieldActiveList:
			c.Watering1()
		await get_tree().create_timer(3.0, false).timeout
		for c: FieldPerform in FieldActiveList:
			c.Watering2()

func _ready() -> void:
	SkillTree.havest.connect(_auto_harvest)
	SkillTree.water.connect(_auto_water)
	Size = GameData.F.currentSize
	if SkillTree.auto_havest:
		_auto_harvest()
	if SkillTree.auto_water:
		_auto_water()
	
	var children=grid_container.get_children()
	for child:FieldPerform in children:
		child.SignEntering.connect(func(obj:FieldPerform):
			if Mouse.mos==Mouse.ToolMode.SICKLE:
				var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetHavestRange())
				for c:FieldPerform in FieldActiveList:
					var pos:=Vector2(c.x,c.y)
					if pos in OpList:
						c.FrameVisible=true	
			if Mouse.mos==Mouse.ToolMode.WATERING_CAN:
				var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetWateringRange())
				for c:FieldPerform in FieldActiveList:
					var pos:=Vector2(c.x,c.y)
					if pos in OpList:
						c.FrameVisible=true	
			
			)
			
			
		child.SignExit.connect(func(obj:FieldPerform):
			if Mouse.mos==Mouse.ToolMode.SICKLE:
				var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetHavestRange())
				for c:FieldPerform in FieldActiveList:
					var pos:=Vector2(c.x,c.y)
					if pos in OpList:
						c.FrameVisible=false	
			
			if Mouse.mos==Mouse.ToolMode.WATERING_CAN:
				var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetWateringRange())
				for c:FieldPerform in FieldActiveList:
					var pos:=Vector2(c.x,c.y)
					if pos in OpList:
						c.FrameVisible=false	
			
			
			
			
			)
		
		child.SignSickle.connect(func(obj:FieldPerform):
			var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetHavestRange())
			for c:FieldPerform in FieldActiveList:
				var pos:=Vector2(c.x,c.y)
				if pos in OpList:
					c.sickle()
					
			
			)
		child.SignWatering1.connect(func(obj:FieldPerform):
			var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetWateringRange())
			for c:FieldPerform in FieldActiveList:
				var pos:=Vector2(c.x,c.y)
				if pos in OpList:
					c.Watering1()	
			
			)
		child.SignWatering2.connect(func(obj:FieldPerform):
			var OpList:=RangeOp(Vector2(obj.x,obj.y),SkillTree.GetWateringRange())
			for c:FieldPerform in FieldActiveList:
				var pos:=Vector2(c.x,c.y)
				if pos in OpList:
					c.Watering2()	
			
			
			
			)
		
		
		
		
		
		
		
		
