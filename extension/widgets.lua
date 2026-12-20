local Widgets={}

local icons={
  record={"01110","11111","11111","11111","01110"},
  pause={"11011","11011","11011","11011","11011"},
  play={"10000","11100","11111","11100","10000"},
  stop={"11111","11111","11111","11111","11111"}
}

function Widgets.icon(ctx,name,color,left,top)
  ctx.color=color or Color{r=140,g=158,b=173}
  for y,row in ipairs(icons[name]) do
    for x=1,#row do
      if row:sub(x,x)=="1" then ctx:fillRect(Rectangle((left or 0)+(x-1)*2,(top or 0)+(y-1)*2,2,2)) end
    end
  end
end

local controls={
  {x=0,w=52,command="Record",icon="record",label="REC"},
  {x=54,w=26,command="Pause",icon="pause"},
  {x=82,w=26,command="Resume",icon="play"},
  {x=110,w=26,command="Stop",icon="stop"}
}

local menuWidth=22

function Widgets.barCommand(x,y,action,width)
  if y<0 or y>=20 then return end
  if x>=width-menuWidth and x<width then return "Menu" end
  if action=="Relink" and x>=0 and x<136 then return "Relink" end
  for _,control in ipairs(controls) do
    if x>=control.x and x<control.x+control.w then return control.command end
  end
end

function Widgets.recordingBar(ctx,ui)
  local ink=Color{r=48,g=40,b=55}
  local cream=Color{r=255,g=242,b=219}
  local red=Color{r=176,g=42,b=64}
  local face=Color{r=219,g=205,b=191}
  local muted=Color{r=139,g=129,b=132}
  local running=ui.action=="Pause"
  local function button(x,w,active)
    ctx.color=ink
    ctx:fillRect(Rectangle(x,0,w,20))
    ctx.color=active and ink or cream
    ctx:fillRect(Rectangle(x+1,1,w-2,17))
    ctx.color=active and red or face
    ctx:fillRect(Rectangle(x+2,2,w-3,16))
  end
  ctx.color=Color{r=190,g=176,b=180}
  local menuX=ctx.width-menuWidth
  ctx:fillRect(Rectangle(0,0,ctx.width,20))
  button(menuX,menuWidth,false)
  for _,control in ipairs(controls) do
    local command=control.command
    local selected=command=="Record" and running
    local enabled=ui.enabled and (command==ui.action or
      (command=="Stop" and (running or ui.action=="Resume")))
    button(control.x,control.w,selected)
    if control.icon then
      local color=selected and cream or not enabled and muted or command=="Record" and red or ink
      Widgets.icon(ctx,control.icon,color,control.x+7,5)
      if control.label then ctx:fillText(control.label,21,5) end
    end
  end
  if ui.action=="Relink" then
    button(0,136,false)
    ctx.color=ink
    ctx:fillText("Link Recording...",18,5)
  end
  ctx.color=ink
  local prefix=ui.elapsed.."    "
  local available=menuX-142-5-ctx:measureText(prefix).width
  local name=ui.name
  if ctx:measureText(name).width>available then
    local limit=available-ctx:measureText("...").width
    while #name>0 and ctx:measureText(name).width>limit do
      name=name:sub(1,utf8.offset(name,-1)-1)
    end
    name=limit>=0 and name.."..." or ""
  end
  ctx:fillText(prefix..name,142,5)
  for i=0,3 do
    ctx:fillRect(Rectangle(menuX+7+i,ui.menu and 11-i or 8+i,8-i*2,1))
  end
end


function Widgets.thumbnail(ctx,image)
  if not image then return end
  local scale=math.min(ctx.width/image.width,ctx.height/image.height)
  local w,h=math.max(1,math.floor(image.width*scale)),math.max(1,math.floor(image.height*scale))
  ctx:drawImage(image,image.bounds,Rectangle((ctx.width-w)//2,(ctx.height-h)//2,w,h))
end

function Widgets.timeline(dlg,state,onScrub,onRange)
  local width=1
  local dragging,anchor,last
  local function pixel(position,count)
    return math.floor((position-1)*math.max(0,width-1)/math.max(1,count-1)+0.5)
  end
  local function position(x,count)
    return 1+math.floor(math.max(0,math.min(1,x/math.max(1,width-1)))*(count-1)+0.5)
  end
  local function drag(ev)
    if not dragging then return end
    local _,_,rangeCount=state()
    if rangeCount<1 then return end
    local current=position(ev.x,rangeCount)
    if current==last then return end
    last=current
    if anchor then onRange(math.min(anchor,current),math.max(anchor,current))
    else onScrub(current) end
  end
  dlg:canvas{id="timeline",width=360,height=18,hexpand=true,vexpand=false,
    onpaint=function(ev)
      local ctx=ev.context
      width=ctx.width
      local count,frame,rangeCount,first,final=state()
      ctx.color=Color{r=55,g=61,b=73}
      ctx:fillRect(Rectangle(0,4,width,10))
      if rangeCount>0 then
        local left,right=pixel(first,rangeCount),pixel(final,rangeCount)
        ctx.color=Color{r=74,g=117,b=149}
        ctx:fillRect(Rectangle(left,5,math.max(1,right-left+1),8))
      end
      if count>0 then
        ctx.color=Color{r=246,g=213,b=132}
        ctx:fillRect(Rectangle(pixel(frame,rangeCount),1,2,16))
      end
    end,
    onmousedown=function(ev)
      if ev.button~=MouseButton.LEFT then return end
      local count,_,rangeCount=state()
      if (ev.shiftKey and rangeCount<1) or (not ev.shiftKey and count<1) then return end
      dragging,last=true,nil
      anchor=ev.shiftKey and position(ev.x,rangeCount) or nil
      drag(ev)
    end,
    onmousemove=drag,
    onmouseup=function(ev)
      if ev.button~=MouseButton.LEFT then return end
      drag(ev)
      dragging,anchor,last=false,nil,nil
    end}
end

return Widgets
