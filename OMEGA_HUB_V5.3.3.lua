-- Ω Omega Hub V5.3.2 | Arena local de práctica
-- Un LocalScript de Roblox. Las fichas de la arena solo existen en esta interfaz.
-- Sin paquetes externos, conexiones a partidas, lectura de jugadores ni llamadas de red.
local function bound(x,a,b) return math.max(a,math.min(x,b)) end
local function copy(t) local o={} for k,v in pairs(t) do o[k]=v end return o end
local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end
local function gameModel()
    local m={flags={},p={alias="JonIbis213",level=1,emblem=1,scale=100,opacity=98,hue=139,font=12,speed=100,fps=45,range=130,
        follow=65,lead=40,force=215,life=100,base=25,spread=5,radius=24,burst=36,
        orbit=48,gap=250,strafe=110,lockTime=250,zone=20,toss=1200,move=160,
        idle=30,next=3,reflect=3,maxSpeed=140,peek=600,shield=30,pulseSpeed=390,
        batch=5,target=1,map=1,ban=2,profile=1,menuKey=1,pattern=1,style=1},
        time=0,phase="play",phaseTime=0,paused=true,msg="",note=0,turn=0,wins=0,
        wallet=0,owed=0,room=1,visits=0,shots=0,hits=0,contacts=0,points=0,order=0,
        maps={"Prisma","Jardín","Delta"},tools={"Luz","Onda","Destello"},activeMap=1}
    local f,p=m.flags,m.p
    local initial=copy(p)
    local profiles={}
    local function say(text)
        m.msg=text;m.note=3.4
    end
    m.say=say
    local function phase(name)
        m.phase=name;m.phaseTime=0
    end
    local function claim()
        if m.owed>0 then
            say("Premio de práctica  +"..m.owed)
            m.wallet=m.wallet+m.owed;m.owed=0
        else say("Sin premios pendientes") end
    end
    local function finish(won)
        if m.phase~="play" then return end
        phase(won and "won" or "lost")
        if won then
            m.wins=m.wins+1;m.owed=m.owed+10
            if f.claim then claim() end
        end
        say(won and "Victoria local  ·  +10 fichas" or "Fin de ronda  ·  pulsa Nueva")
    end
    local function start(same)
        m.turn=m.turn+1
        if not same then
            m.activeMap=f.vote and p.map or (m.turn-1)%3+1
            m.restricted=f.ban and p.ban or 0
        end
        m.wall=({314,392,220})[m.activeMap]
        m.top=({37,15,72})[m.activeMap]
        m.bottom=m.top+49
        m.hero={x=56,y=74,health=p.life,shield=p.shield,vx=0,vy=0}
        m.bots={}
        for i,name in ipairs({"NOVA","ECO","LUX","AXI"}) do
            local x=127+i*100
            local y=({34,100,51,110})[i]
            m.bots[i]={id=i,name=name,x=x,y=y,baseX=x,baseY=y,hp=100,vx=0,vy=0,mark=0,
                mod=i==2,guard=i==3,bounce=i==4,rate=({15,22,28,185})[i],facing=-1}
        end
        m.aim={x=220,y=42}
        m.keys={};m.cool={};m.pulses={};m.grenades=1;m.flashes=1;m.ammo=p.batch
        m.nextBot=2.8;m.ticks=0;m.afk=0;m.goalX=nil;m.goalY=nil;m.blink=0;m.hidden=f.burrow or f.peek or false;m.nextPull=0;m.zoneHit=0;m.special=nil
        m.stun=0;m.zoom=false;m.scopeEnd=0;m.tool=m.restricted==1 and 2 or 1
        m.other=nil;m.equip=0;m.reload=0;m.queue=0;m.restore=nil;m.hitCue=0
        phase("play")
        say("Ronda "..m.turn.."  ·  "..m.maps[m.activeMap].."  ·  toca el tablero")
    end
    m.start=start
    local function ready(k,delay)
        if f.allcd or f[k] then return true end
        if (m.cool[k] or 0)>0 then return false end
        m.cool[k]=delay
        return true
    end
    local function pick(auto)
        local best,score=nil,math.huge
        for _,b in ipairs(m.bots) do
            if b.hp>0 and not (auto and ((f.ignoreBounce and b.bounce) or (f.ignoreShield and b.guard))) then
                local d=distance(m.aim,b)
                if (not auto or d<=p.range) and (p.target==1 or b.id==p.target-1) then
                    if d<score then best,score=b,d end
                end
            end
        end
        return best
    end
    m.pick=pick
    local function hit(b,amount)
        if m.phase~="play" or not b or b.hp<=0 then return end
        b.mark=0.16
        b.hp=math.max(0,b.hp-amount)
        m.contacts=m.contacts+1
        if b.hp<=0 then
            m.points=m.points+1
            for _,other in ipairs(m.bots) do if other.hp>0 then return end end
            finish(true)
        end
    end
    local function hurt(value,kind)
        if m.phase~="play" then return end
        local h=m.hero
        if f.god or m.hidden or (kind=="fall" and f.fall) or (kind=="katana" and f.antiKatana) then
            say("Daño bloqueado");return
        end
        if kind=="katana" and f.parry then
            hit(pick(false),p.base);say("Parada  ·  efecto devuelto");return
        end
        if f.infiniteShield then h.shield=math.max(1,p.shield);say("Escudo recargado");return end
        local absorbed=math.min(value,h.shield)
        h.shield=h.shield-absorbed
        h.health=math.max(f.last and 1 or 0,h.health-value+absorbed)
        m.hitCue=0.25
        if h.health<=0 then finish(false) end
    end
    m.hurt=hurt
    local function crosses(a,b)
        if (a.x-m.wall)*(b.x-m.wall)>=0 then return false end
        local y=a.y+(b.y-a.y)*(m.wall-a.x)/(b.x-a.x)
        return y>=m.top and y<=m.bottom
    end
    local function impact(t)
        if not t.instant and not f.wall and crosses(t,t.goal) then say("Barrera  ·  pulso detenido");return end
        local best,d=nil,math.huge
        for _,b in ipairs(m.bots) do
            local dist=distance(b,t.goal)
            if b.hp>0 and dist<d then best,d=b,dist end
        end
        if t.lock and t.lock.hp>0 then best,d=t.lock,0 end
        if not best or d>(f.expand and p.radius or 12) then say("Fuera del círculo");return end
        if best.bounce then
            best.bounce=false;hurt(8,"bounce");say("AXI refleja el primer pulso");return
        end
        if best.guard then best.guard=false;say("LUX pierde la barrera");return end
        if not t.unscored then m.hits=m.hits+1 end
        hit(best,p.base)
    end
    local function reload()
        if m.reload==0 and m.ammo<p.batch then m.reload=0.85 end
    end
    local function launch()
        if m.phase~="play" or m.hidden or m.equip>0 or m.reload>0 then return false end
        if m.restricted==1 then say("Luz está excluida en esta ronda");return false end
        if m.ammo<=0 then reload();say("Recargando");return false end
        if not ready("shotcd",p.gap/1000) then return false end
        local h=m.hero
        local chosen=(f.silent or f.flick or f.never or f.project) and pick(true) or nil
        local x,y=m.aim.x,m.aim.y
        if chosen then
            x,y=chosen.x+chosen.vx*p.lead/1000,chosen.y+chosen.vy*p.lead/1000
            if f.flick then m.aim.x=x;m.aim.y=y end
        end
        m.ammo=m.ammo-1;m.shots=m.shots+1
        if not f.steady then m.aim.y=math.max(5,m.aim.y-6) end
        if not f.accurate and not f.never then
            local spread=p.spread*(m.zoom and 0.4 or 1)
            x=x+math.sin(13*m.shots)*spread;y=y+math.cos(7*m.shots)*spread
        end
        local t={x=h.x,y=h.y,goal={x=x,y=y},elapsed=0,instant=f.project==true}
        if chosen and (f.never or f.project) then t.lock=chosen end
        t.life=math.max(0.06,distance(t,t.goal)/p.pulseSpeed)
        if t.instant then impact(t)
        elseif #m.pulses<48 then m.pulses[#m.pulses+1]=t end
        if m.ammo==0 and f.reload then reload() end
        return true
    end
    m.launch=launch
    local function pulseArea()
        local a=m.special
        m.special=nil
        if not a then return end
        m.zoneHit=0.42;m.zoneX=a.x;m.zoneY=a.y
        for _,b in ipairs(m.bots) do
            if distance(a,b)<p.burst then hit(b,p.base*2) end
        end
    end
    local function toss(b,sign)
        if b then b.vx=sign*p.force;b.vy=-p.force*0.68 end
    end
    local function applyFlings(key)
        if key=="tossSelf" then toss(m.hero,1)
        elseif key=="tossBot" then toss(pick(false),-1)
        else for i,b in ipairs(m.bots) do toss(b,i%2==1 and 1 or -1) end end
    end
    local function setFlag(key,val)
        f[key]=val==true
        m.afk=0
        if key=="burrow" or key=="peek" then m.hidden=f.burrow or (f.peek and m.ticks%(p.peek/500)<p.peek/1000) end
        if not val then return end
        if key=="allcd" then m.cool={} end
        if key=="shotcd" or key=="attackcd" or key=="spincd" or key=="dashcd" then m.cool[key]=nil end
        if key=="claim" and m.owed>0 then claim()
        elseif key=="win" then finish(true)
        elseif key=="reload" and m.ammo==0 then reload()
        elseif key=="grenades" then m.grenades=1
        elseif key=="flashes" then m.flashes=1
        elseif key=="infiniteShield" then m.hero.shield=math.max(1,p.shield)
        elseif key=="tossSelf" or key=="tossBot" or key=="tossAll" then applyFlings(key)
        elseif key=="rescue" and m.phase=="offline" then phase("play")
        elseif key=="stay" and m.phase=="idle" then phase("play") end
    end
    m.set=setFlag
    function m.click(x,y)
        m.aim.x=bound(x,5,615);m.aim.y=bound(y,5,141)
        m.afk=0;m.paused=false
        if m.phase=="idle" then phase("play") end
        if m.phase=="play" then return m.action("use") end
    end
    function m.action(k)
        m.afk=0
        if k=="aliasDefault" then
            p.alias=initial.alias;p.level=initial.level;p.emblem=initial.emblem
            say("Perfil visual restaurado");return
        end
        if k=="practice" then
            for _,key in ipairs({"flick","never","project","silent","auto","aura","win","burrow","peek","ban","strafe","loop","expand"}) do
                setFlag(key,false)
            end
            m.shots=0;m.hits=0;start(false);m.paused=false
            say("Práctica manual. Pulsa sobre las fichas del tablero.");return
        end
        if k=="clearHits" then
            m.shots=0;m.hits=0
            for _,a in ipairs(m.pulses) do a.unscored=true end
            say("Contadores de puntería a cero.");return
        end
        if k=="new" then start(false);m.paused=false;return end
        if k=="pause" then
            if m.phase=="idle" then phase("play");m.paused=false
            else m.paused=not m.paused end
            return
        end
        if k=="claim" then claim();return end
        if k=="break" then
            if m.phase=="play" then phase("offline");m.paused=false
            elseif m.phase=="offline" then phase("play") end
            return
        end
        if k=="lobby" then phase("lobby");m.paused=false;return end
        if k=="next" then m.room=m.room%4+1;start(false);m.paused=false;return end
        if k=="same" then start(true);m.paused=false;return end
        if k=="idle" then m.afk=p.idle;m.paused=false;return end
        if k=="loss" then finish(false);return end
        if k=="reset" then
            for key in pairs(f) do f[key]=false end
            for key,value in pairs(initial) do p[key]=value end
            start(false);m.paused=true;say("Controles restablecidos");return
        end
        if k=="save" then profiles[p.profile]={p=copy(p),flags=copy(f)};say("Perfil "..p.profile.." guardado en la sesión");return end
        if k=="load" then
            local slot=profiles[p.profile]
            if not slot then say("Perfil vacío");return end
            for key,v in pairs(slot.p) do p[key]=v end
            for key in pairs(f) do f[key]=false end
            for key,v in pairs(slot.flags) do f[key]=v end
            start(false);m.paused=true;say("Perfil "..p.profile.." cargado en pausa");return
        end
        if k=="clear" then profiles[p.profile]=nil;say("Perfil borrado");return end
        if m.phase~="play" then say("Pulsa Nueva para iniciar una ronda");return end
        m.paused=false
        local h=m.hero
        local b=pick(false)
        if k=="use" then k=({"pulse","wave","flash"})[m.tool] end
        if k=="pulse" then return launch()
        elseif k=="reload" then reload()
        elseif k=="wave" then
            if m.restricted==2 then say("Onda excluida esta ronda");return end
            if m.special or (m.grenades<=0 and not f.grenades) then say("Onda agotada o en curso");return end
            m.grenades=f.grenades and 1 or 0
            m.special={x=m.aim.x,y=m.aim.y,timer=1.1}
            if f.insta then pulseArea() end
        elseif k=="flash" then
            if m.restricted==3 then say("Destello excluido esta ronda");return end
            if m.flashes>0 or f.flashes then m.stun=3;m.flashes=f.flashes and 1 or 0
            else say("Destello agotado") end
        elseif k=="scope" then
            if m.zoom then m.zoom=false
            elseif f.instantScope then m.zoom=true else m.scopeEnd=0.45 end
        elseif k=="equip" and not m.other then
            local id=m.tool%3+1
            if id==m.restricted then id=id%3+1 end
            if f.instantEquip then m.tool=id else m.other=id;m.equip=0.55 end
        elseif k=="melee" and b and ready("attackcd",0.7) then
            if distance(b,h)<=p.orbit then
                local behind=f.back or (h.x-b.x)*b.facing<0
                hit(b,behind and 100 or p.base)
            else say("Acerca tu ficha con Dash") end
        elseif k=="dash" and ready("dashcd",1.3) then
            local goal=b or m.aim
            local len=math.max(distance(h,goal),1)
            local length=bound(len-16,0,p.move)/len
            h.x=h.x+(goal.x-h.x)*length;h.y=h.y+(goal.y-h.y)*length
        elseif k=="spin" and ready("spincd",1.7) then
            m.zoneX=h.x;m.zoneY=h.y;m.zoneHit=0.42
            for _,other in ipairs(m.bots) do if distance(h,other)<=p.burst then hit(other,p.base) end end
        elseif k=="fall" then hurt(48,"fall")
        elseif k=="katana" then hurt(35,"katana")
        elseif k=="damage" then hurt(150,"direct")
        elseif k=="near" and b then h.x=bound(b.x-22,10,610);h.y=b.y
        elseif k=="behind" and b then h.x=bound(b.x+22,10,610);h.y=b.y
        end
    end
    function m.update(dt)
        if m.paused then return end
        dt=math.min(dt,0.12)*p.speed/100
        m.time=m.time+dt;m.phaseTime=m.phaseTime+dt;m.note=math.max(0,m.note-dt)
        if m.phase~="play" then
            if m.phase=="offline" and f.rescue and m.phaseTime>=p.next then phase("play");say("Sesión local recuperada")
            elseif m.phase=="lobby" and f.queue and m.phaseTime>=p.next then start(false)
            elseif m.phase=="idle" and f.stay then phase("play");m.afk=0
            elseif (m.phase=="won" or m.phase=="lost") and m.phaseTime>=p.next then
                if f.hop then m.room=m.room%4+1;m.visits=m.visits+1;start(false)
                elseif f.rematch then start(true)
                elseif f.again then start(false)
                elseif f.queue then phase("lobby") end
            end
            return
        end
        if f.win then finish(true);return end
        m.afk=m.afk+dt
        if m.afk>=p.idle and not f.stay then phase("idle");return end
        m.ticks=m.ticks+dt
        for k,t in pairs(m.cool) do m.cool[k]=math.max(0,t-dt) end
        for _,key in ipairs({"stun","zoneHit","hitCue","blink"}) do m[key]=math.max(0,m[key]-dt) end
        if m.scopeEnd>0 then m.scopeEnd=math.max(0,m.scopeEnd-dt);if m.scopeEnd==0 then m.zoom=true end end
        if m.equip>0 then m.equip=math.max(0,m.equip-dt);if m.equip==0 then m.tool=m.other;m.other=nil end end
        if m.reload>0 then m.reload=math.max(0,m.reload-dt);if m.reload==0 then m.ammo=p.batch end end
        if m.special then m.special.timer=m.special.timer-dt;if m.special.timer<=0 then pulseArea() end end
        for i=#m.pulses,1,-1 do
            local a=m.pulses[i];a.elapsed=a.elapsed+dt
            if a.elapsed>=a.life then table.remove(m.pulses,i);impact(a) end
        end
        if m.phase~="play" then return end
        m.hidden=f.burrow or (f.peek and m.ticks%(p.peek/500)<p.peek/1000)
        local function drift(o)
            o.x=o.x+o.vx*dt;o.y=o.y+o.vy*dt
            local friction=math.exp(-2.6*dt)
            o.vx=o.vx*friction;o.vy=o.vy*friction
            if o.x<13 or o.x>607 then o.vx=-o.vx; o.x=bound(o.x,13,607) end
            if o.y<18 or o.y>128 then o.vy=-o.vy; o.y=bound(o.y,18,128) end
        end
        local h=m.hero
        drift(h)
        for _,b in ipairs(m.bots) do
            drift(b);b.mark=math.max(0,b.mark-dt)
            if m.stun<=0 and b.hp>0 and p.pattern~=3 then
                local speed=math.min(b.rate,50)*dt
                b.x=bound(b.x+math.cos(m.ticks*1.6+b.id)*speed,16,604)
                b.y=bound(b.y+math.sin(m.ticks*2.7+b.id)*speed*0.65,19,127)
                if p.pattern==2 then b.x=b.x+bound(h.x-b.x,-speed,speed)*0.7 end
            end
        end
        local target=pick(false)
        if f.strafe and target then
            local angle=m.ticks*p.strafe*math.pi/180
            h.x=bound(target.x+p.orbit*math.cos(angle),14,606)
            h.y=bound(target.y+p.orbit*math.sin(angle),16,130)
        end
        if f.loop then
            m.nextPull=(m.nextPull or 0)-dt
            if m.nextPull<=0 then
                for _,b in ipairs(m.bots) do
                    local a=b.id*math.pi/2
                    b.x=bound(h.x+math.cos(a)*32,13,607);b.y=bound(h.y+math.sin(a)*32,18,128)
                end
                m.nextPull=p.toss/1000
            end
        else m.nextPull=0 end
        if f.farm then
            m.queue=m.queue+dt
            if m.queue>=1 then m.wallet=m.wallet+1;m.queue=m.queue-1 end
        end
        if f.aura and ready("aura",0.52) then
            for _,b in ipairs(m.bots) do if distance(h,b)<p.orbit then hit(b,p.base) end end
        end
        if f.auto and target and m.phase=="play" then
            m.aim.x=target.x;m.aim.y=target.y
            if m.ammo==0 then reload() end
            if m.blink<=0 then launch();m.blink=math.max(0.08,p.lockTime/1000) end
        end
        if m.stun<=0 and m.phase=="play" then
            m.nextBot=m.nextBot-dt
            if m.nextBot<=0 then
                m.nextBot=p.reflect;m.order=m.order+1
                hurt(11,m.order%2==0 and "katana" or "direct")
            end
        end
    end
    function m.tag(b)
        if f.mod and b.mod then return "MOD · "..b.name end
        if f.anomaly and b.rate>p.maxSpeed then return "Δ · "..b.name end
        return b.name
    end
    start(false)
    return m
end

-- Definiciones de las pestañas. Las etiquetas corresponden a las 50 opciones de la lista.
local groups={}
local panels
local function tab(name)
    panels={name=name,{},{}}
    groups[#groups+1]=panels
end
local function block(side,title,...)
    local list=panels[side]
    list[#list+1]={title=title,rows={...}}
end
local function check(id,label,help) return {kind="check",id=id,label=label,help=help} end
local function slider(id,label,lo,hi,step,suffix)
    return {kind="slider",id=id,label=label,lo=lo,hi=hi,step=step,suffix=suffix or ""}
end
local function options(id,label,items) return {kind="option",id=id,label=label,items=items} end
local function actions(...) return {kind="actions",items={...}} end
local function tip(s) return {kind="tip",text=s} end
local function meter(id) return {kind="meter",id=id} end
local function target() return options("target","Target",{"Auto","Nova","Eco","Lux","Axi"}) end
local function pulseButtons() return actions({"pulse","Pulso"},{"scope","Zoom"},{"equip","Equipar"}) end

tab("Aim")
block(1,"Aim Assist",
    check("flick","Flickbot","Desplaza la mira hasta la ficha al lanzar un pulso dentro del radio."),
    check("never","No Miss","El pulso sigue a la ficha elegida. Las defensas y la pared siguen activas."),
    slider("range","Field of View",15,320,5," px"),
    slider("lead","Prediction",0,250,5," ms"),
    slider("pulseSpeed","Projectile speed",100,900,10," px/s"),
    target(),
    check("project","Projectile TP","El efecto del pulso llega al instante a la ficha seleccionada."))
block(1,"Cursor",
    slider("follow","Smoothing",0,100,1,"%"),
    slider("zone","Crosshair size",8,34,2," px"))
block(2,"Silent Aim",
    check("silent","Silent Aim","Corrige el destino del pulso sin mover la mira del tablero."),
    check("ignoreBounce","Silent Aim Ignore Deflecting","Omite AXI mientras refleje pulsos en la arena."),
    check("ignoreShield","Silent Aim Ignore Shielded","Omite LUX mientras tenga su barrera inicial."),
    slider("lockTime","Auto interval",80,850,10," ms"))
block(2,"Practice",
    options("pattern","Bot motion",{"Ondas","Acercarse","Quietos"}),
    options("style","Crosshair",{"Cruz","Punto","Anillo"}),
    meter("precision"),{kind="gauge",id="accuracy"},
    pulseButtons(),
    tip("Pulsa sobre una ficha. LUX tiene escudo y AXI refleja el primer pulso."))
tab("Rage")
block(1,"Automation",
    check("auto","Autokill","Envía pulsos automáticamente al objetivo del tablero."),
    check("aura","Melee Aura","Activa el toque a corta distancia dos veces por segundo."),
    check("parry","Auto Katana Parry","Devuelve al bot una señal de katana recibida."),
    check("back","Always Backstab","El toque cercano siempre aplica el bonus trasero."),
    check("insta","Insta Grenade","Activa la onda sin esperar al temporizador."),
    check("grenades","Always Grenade","Conserva una carga de onda en la arena."),
    check("flashes","Always Flashbang","Conserva un destello de pausa para los bots."))
block(1,"Timing",
    check("allcd","No Cooldowns","Quita las esperas del pulso, el toque, el dash y el giro."),
    check("shotcd","No Shoot Cooldown","Elimina la pausa entre dos pulsos del tablero."),
    check("attackcd","No Attack Cooldown","Permite repetir Toque sin esperar."),
    check("dashcd","No Dash Cooldown","Permite repetir Dash sin esperar."),
    check("spincd","No Spin Cooldown","Permite repetir Giro sin esperar."))
block(2,"Pulse",
    check("steady","No Recoil","Evita que la mira suba al pulsar."),
    check("accurate","No Spread","Elimina la desviación del punto de llegada."),
    check("instantScope","Instant Scope","Activa el zoom sin esperar 450 ms."),
    check("instantEquip","Instant Equip Weapons","Cambia la herramienta local sin espera."),
    check("reload","Auto Reload","Recarga las fichas de pulso al llegar a cero."),
    check("strafe","Target Strafe","La ficha verde gira alrededor del objetivo."),
    check("expand","Hitbox Expander","Amplía el radio de contacto de las fichas locales."))
block(2,"Round",
    check("farm","Autofarm","Suma una ficha de práctica por segundo."),
    check("win","Autowin","Termina la ronda de prueba con victoria local."),
    actions({"melee","Toque"},{"wave","Onda"},{"flash","Destello"}),
    pulseButtons())
tab("ESP")
block(1,"Detection",
    check("mod","Mod Detector","Identifica a ECO, el árbitro ficticio de la ronda."),
    check("anomaly","Hacker Detector","Marca la velocidad simulada que supere el umbral. No analiza personas."),
    slider("maxSpeed","Speed threshold",15,220,5," px/s"),
    meter("rates"),
    tip("ECO tiene el rol de árbitro. AXI tiene un valor de prueba de 185 px/s."))
block(2,"Barriers",
    check("wall","Wallbang","Permite que un pulso atraviese la barrera del tablero."),
    slider("radius","Expanded radius",13,45,1," px"),
    slider("spread","Pulse spread",0,20,1," px"),
    target(),
    actions({"pulse","Pulso"},{"reload","Recargar"}))
tab("Movement")
block(1,"Motion",
    check("fall","No Fall Damage","Cancela la penalización de la prueba Caída."),
    check("god","God Mode","Bloquea todos los daños de la arena."),
    slider("move","Dash length",40,320,5," px"),
    slider("orbit","Orbit / melee radius",24,94,2," px"),
    slider("strafe","Orbit speed",30,320,5," °/s"),
    actions({"dash","Dash"},{"spin","Giro"},{"fall","Caída"}))
block(2,"Position",
    target(),meter("position"),
    actions({"near","Ir al lado"},{"behind","Ir detrás"}),
    actions({"melee","Toque"},{"katana","Katana"}),
    tip("La posición de la ficha verde cambia con Dash, los saltos y Target Strafe."))
tab("World")
block(1,"Rules",
    check("vote","Auto Vote Maps","Usa el mapa elegido en la próxima ronda nueva."),
    options("map","Next map",{"Prisma","Jardín","Delta"}),
    check("ban","Auto Ban Weapons","Excluye una herramienta en la siguiente ronda nueva."),
    options("ban","Exclude",{"Luz","Onda","Destello"}),
    check("claim","Auto Claim Rewards","Recoge las fichas pendientes de cada victoria local."),
    meter("prize"),
    actions({"claim","Recoger"},{"new","Nueva ronda"}))
block(2,"Balance",
    slider("base","Pulse power",5,100,5,""),
    slider("batch","Charge capacity",1,15,1,""),
    slider("burst","Wave radius",20,125,5," px"),
    slider("gap","Pulse delay",50,1000,50," ms"),
    tip("El mapa y la exclusión cambian al pulsar Nueva. La revancha conserva las reglas actuales."))
tab("Teleports")
block(1,"Positions",
    check("loop","TP All Players Loop","Agrupa las cuatro fichas de bots en torno a la tuya cada cierto tiempo."),
    slider("toss","Group interval",300,3000,100," ms"),
    check("burrow","Underground Mode","Oculta tu ficha bajo la cuadrícula. No recibe ni lanza pulsos."),
    check("peek","Void Spam Peek","Alterna entre aparecer y ocultarse mientras corre el reloj."),
    slider("peek","Peek interval",200,2000,50," ms"),
    meter("position"))
block(2,"Impulse",
    target(),
    slider("force","Impulse",80,520,10," px/s"),
    check("tossSelf","Fling","Impulsa una vez tu ficha verde."),
    check("tossBot","Fling Target","Impulsa una vez el bot seleccionado."),
    check("tossAll","Fling All Players","Impulsa una vez las cuatro fichas de bots."),
    tip("Los impulsos se activan al pulsar. Prueba con los bots quietos para ver el recorrido."))
tab("Players")
block(1,"Defense",
    check("antiKatana","Anti-Katana","Ignora las señales de katana de esta ronda."),
    check("last","Anti-Kill","Mantiene un punto de vida cuando la ficha queda a cero."),
    check("infiniteShield","Infinite Shield","Mantiene el escudo cuando recibes daño en la práctica."),
    slider("life","Starting health",25,200,5," HP"),
    slider("shield","Starting shield",0,100,5," HP"),
    slider("reflect","Bot interval",1,10,1," s"))
block(2,"Test",
    meter("health"),
    actions({"katana","Katana"},{"damage","Impacto"},{"fall","Caída"}),
    actions({"near","Acercar"},{"new","Nueva"}),
    tip("Impacto aplica 150 puntos a tu ficha. Los valores iniciales se usan al empezar otra ronda."))
tab("Configs")
block(1,"Interface",
    slider("scale","Menu scale",70,135,5,"%"),
    slider("opacity","Opacity",60,100,1,"%"),
    slider("hue","Accent hue",0,360,1,"°"),
    slider("font","Text size",10,15,1," px"),
    slider("fps","Refresh rate",15,60,5," Hz"),
    options("style","Crosshair",{"Cruz","Punto","Anillo"}))
block(1,"Profiles",
    options("profile","Session slot",{"Perfil 1","Perfil 2","Perfil 3"}),
    actions({"save","Guardar"},{"load","Cargar"},{"clear","Borrar"},{"reset","Reset"}))
block(2,"Session simulator",
    options("menuKey","Menu key",{"K","Insert","RightShift","F6"}),
    check("rescue","Auto Rejoin","Recupera la sesión local tras pulsar Corte."),
    check("queue","Auto Queue","Inicia una partida de práctica desde la sala de espera."),
    check("hop","Auto Hop Servers","Cambia de sala ficticia al terminar la ronda."),
    check("rematch","Auto Rematch","Repite la misma arena al terminar."),
    check("again","Auto Play Again","Pasa al siguiente mapa al terminar."),
    check("stay","Anti-AFK","Evita la pausa de inactividad del minijuego. No envía entradas."),
    slider("next","Transition delay",1,10,1," s"),
    slider("idle","Idle timer",5,120,5," s"),
    slider("speed","Simulation speed",25,175,5,"%"),
    actions({"break","Corte"},{"lobby","Sala"},{"idle","Inactivo"}),
    actions({"loss","Fin de ronda"},{"next","Otra sala"}))

tab("Legit")
block(1,"Práctica manual",
    tip("Elige el movimiento de las fichas y pulsa Empezar para abrir una ronda sin ayudas de puntería."),
    options("pattern","Bot motion",{"Ondas","Acercarse","Quietos"}),
    actions({"practice","Empezar"},{"pause","Pausa / seguir"}),
    actions({"pulse","Pulso"},{"reload","Recargar"},{"scope","Zoom"}))
block(2,"Precisión",
    meter("precision"),meter("ratio"),
    actions({"clearHits","Borrar estadísticas de puntería"}),
    tip("Toca las fichas del tablero. Los pulsos que detengan las barreras también cuentan como intentos."))
tab("Spoof")
block(1,"Perfil local",
    {kind="input",id="alias",label="Alias"},
    slider("level","Nivel visible",1,999,1),
    options("emblem","Distintivo",{"Local","Estrella","Élite","Leyenda"}),
    actions({"aliasDefault","Restaurar perfil visual"}))
block(2,"Vista previa",
    meter("identity"),
    tip("El alias y el nivel solo aparecen en este menú. Usa hasta 16 caracteres para el alias."),
    actions({"toConfigs","Abrir perfiles en Configs"}))
tab("Credits")
block(1,"Omega Hub   /   v5.3.2",
    tip("Diseño del menú de JonIbis213. Arena de práctica con cuatro fichas locales para Roblox Studio."),
    meter("session"),
    actions({"toAim","Ir a Aim"},{"toConfigs","Abrir Configs"}))
block(2,"Controles",
    meter("keys"),
    tip("Arrastra la cabecera para mover la ventana. Minimizar pausa la arena. Al cerrar se borran los perfiles de esta sesión."),
    actions({"center","Centrar ventana"},{"reset","Restablecer"}))

-- El orden sigue el boceto de la ventana.
local ordering={"Aim","Rage","ESP","Movement","World","Legit","Teleports","Spoof","Configs","Players","Credits"}
local byName={}
for _,g in ipairs(groups) do byName[g.name]=g end
for i,k in ipairs(ordering) do groups[i]=assert(byName[k]) end
local badges={"LOCAL","ESTRELLA","ÉLITE","LEYENDA"}
local function shortAlias(s)
    s=s:gsub("%c",""):gsub("^%s+",""):gsub("%s+$","")
    if s=="" then return "JonIbis213" end
    return s:sub(1,(utf8.offset(s,17) or (#s+1))-1)
end

local function launchMenu()
    local client=game:GetService("Players").LocalPlayer
    assert(client,"Usa un LocalScript en StarterPlayerScripts.")
    local host=client:WaitForChild("PlayerGui")
    local uis=game:GetService("UserInputService")
    local rs=game:GetService("RunService")
    local name="OmegaArena532"
    local previous=host:FindFirstChild("OmegaArena531")
    if previous then previous:Destroy() end
    local old=host:FindFirstChild(name)
    if old then old:Destroy() end
    local m=gameModel()
    local p,f=m.p,m.flags
    local alive=true
    local events={}
    local function on(signal,fn) events[#events+1]=signal:Connect(fn) end
    local function retire()
        if not alive then return end
        alive=false
        for _,e in ipairs(events) do e:Disconnect() end
        events={}
    end
    local screen=Instance.new("ScreenGui")
    screen.Name=name;screen.IgnoreGuiInset=false;screen.ResetOnSpawn=false
    screen.DisplayOrder=35;screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    screen.Parent=host
    on(screen.Destroying,retire)
    local rgb=Color3.fromRGB
    local deep,inset,edge,track=rgb(5,14,16),rgb(8,21,23),rgb(32,57,51),rgb(22,46,40)
    local muted,bright,alert,aqua=rgb(138,162,154),rgb(225,237,230),rgb(248,156,120),rgb(113,200,215)
    local accent=Color3.fromHSV(p.hue/360,0.56,0.99)
    local px=UDim2.fromOffset
    local function box(parent,kind,key,x,y,w,h,fill,z)
        local o=Instance.new(kind)
        o.Name=key;o.Position=px(x,y);o.Size=px(w,h)
        o.BackgroundColor3=fill or deep;o.BackgroundTransparency=fill and 0 or 1
        o.BorderSizePixel=0;o.ZIndex=z or 1
        if kind=="TextButton" or kind=="TextLabel" or kind=="TextBox" then
            o.Text="";o.TextColor3=bright;o.TextSize=12;o.Font=Enum.Font.Gotham
            o.TextXAlignment=Enum.TextXAlignment.Left;o.TextTruncate=Enum.TextTruncate.AtEnd
            if kind=="TextButton" then o.AutoButtonColor=false end
        end
        o.Parent=parent
        return o
    end
    local function panel(parent,key,x,y,w,h,bg,z) return box(parent,"Frame",key,x,y,w,h,bg,z) end
    local function corner(o,r)
        local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=o
    end
    local function border(o,col,thick)
        local a=Instance.new("UIStroke")
        a.Color=col;a.Thickness=thick or 1;a.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        a.Parent=o;return a
    end
    local function label(parent,key,text,x,y,w,h,col,size,bold,align,z)
        local t=box(parent,"TextLabel",key,x,y,w,h,nil,z)
        t.Text=text;t.TextColor3=col or bright;t.TextSize=size or 12
        if bold then t.Font=Enum.Font.GothamBold end
        t.TextXAlignment=Enum.TextXAlignment[align or "Left"]
        return t
    end
    local function button(parent,key,text,x,y,w,h,callback,bg,z)
        local o=box(parent,"TextButton",key,x,y,w,h,bg,z)
        o.Text=text;o.TextSize=11;o.TextXAlignment=Enum.TextXAlignment.Center
        o.Font=Enum.Font.GothamBold
        if bg then
            corner(o,3)
            if key:sub(1,4)~="Tab_" and key~="Main_pause" then
                on(o.MouseEnter,function() o.BackgroundColor3=bg:Lerp(bright,0.12) end)
                on(o.MouseLeave,function() o.BackgroundColor3=bg end)
            end
        end
        on(o.Activated,function() if alive then callback(o) end end)
        return o
    end
    local width,height,compact,left,top,headH=920,632,false,nil,nil,60
    local expanded,drag,sliding,maximized=true,nil,nil,false
    local selected,scrollRows,tabItems,controls,heads=1,{},{},{},{}
    local fit,refresh,render,changeTab,finishDrag,dispatch
    local menuKeys={"K","Insert","RightShift","F6"}
    local ui={cuts={},keys={},frames=0,delta=0}
    local root=panel(screen,"OmegaWindow",0,0,width,height,deep)
    root.Active=true;corner(root,16)
    local line=border(root,edge,1)
    local scale=Instance.new("UIScale");scale.Parent=root
    local upper=panel(root,"Top",0,0,width,headH,nil,10)
    local logo=label(upper,"Omega","Ω",14,0,34,60,accent,29,true,"Center")
    ui.title=label(upper,"Heading","OMEGA HUB",54,0,106,60,bright,15,true)
    ui.alias=label(upper,"User","",176,9,126,24,bright,13,true)
    ui.badge=label(upper,"Level","",176,30,126,19,muted,10,true)
    ui.name=label(upper,"Suite","RIVALS SCRIPTS",315,0,166,60,bright,13,true,"Center")
    ui.omegaL=label(upper,"MarkLeft","Ω",311,0,28,60,muted,18,true,"Center")
    ui.omegaR=label(upper,"MarkRight","Ω",457,0,28,60,muted,18,true,"Center")
    local badge=label(upper,"Version","v5.3.2",493,0,68,60,accent,13,true,"Center")
    for j,x in ipairs({160,302,493,561,808}) do
        ui.cuts[j]=panel(upper,"Separator",x,11,1,38,edge)
    end
    ui.headerRule=panel(upper,"HeaderRule",1,headH-1,width-2,1,edge)
    local grip=panel(upper,"Drag",0,0,561,headH,nil,7);grip.Active=true
    local content=panel(root,"Content",0,headH,width,height-headH,nil)
    local tabStrip=panel(content,"SideTabs",0,0,142,420,nil,5)
    local divider=panel(content,"Rule",142,0,1,420,edge,4)
    ui.bottomRule=panel(content,"BottomRule",1,420,width-2,1,edge,4)
    ui.live=panel(tabStrip,"Live",17,392,6,6,accent);corner(ui.live,3)
    ui.fps=label(tabStrip,"Fps","— FPS",30,382,62,26,muted,10,true)
    local count=label(tabStrip,"Enabled","",81,382,46,26,muted,10,true,"Right")
    local function minimize()
        finishDrag()
        expanded=not expanded;content.Visible=expanded
        if not expanded then m.paused=true end
        fit();refresh();render()
    end
    local function shutdown()
        retire();screen:Destroy()
    end
    local function maximize()
        finishDrag();maximized=not maximized;expanded=true;content.Visible=true
        left=nil;top=nil;fit();refresh();render()
    end
    local minus=button(upper,"Minimize","−",820,16,27,27,minimize,track,9)
    minus.TextSize=17
    ui.max=button(upper,"Maximize","",852,16,27,27,maximize,track,9)
    ui.windowIcon=panel(ui.max,"Box",8,8,11,10,nil,2)
    ui.windowLine=border(ui.windowIcon,bright,1);corner(ui.windowIcon,1)
    local close=button(upper,"Close","×",884,16,27,27,shutdown,rgb(53,34,34),9)
    close.TextColor3=rgb(255,168,152);close.TextSize=18
    for j,cap in ipairs({"Reset","Menú","Cerrar"}) do
        local key=j
        local b=button(upper,"Hotkey"..j,"",0,0,80,30,function()
            if key==1 then dispatch("reset") elseif key==2 then minimize() else shutdown() end
        end,nil,8)
        local k=label(b,"Key"..j,({"Z","K","Supr"})[j],0,4,22,22,accent,10,true,"Center")
        k.BackgroundColor3=track;k.BackgroundTransparency=0;corner(k,4)
        local l=label(b,"Action"..j,cap,27,0,43,30,muted,11,true)
        ui.keys[j]={button=b,code=k,label=l}
    end
    local function position(x,y)
        local v=screen.AbsoluteSize
        local w,h=width*scale.Scale,(expanded and height or headH)*scale.Scale
        left=bound(x,0,math.max(0,v.X-w));top=bound(y,0,math.max(0,v.Y-h))
        root.Position=px(math.floor(left),math.floor(top))
    end
    local function validInput(i)
        return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch
    end
    local function matches(start,i)
        if start.UserInputType==Enum.UserInputType.Touch then return i==start end
        return i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.MouseButton1
    end
    on(grip.InputBegan,function(i)
        if validInput(i) and not drag and not sliding then
            drag={input=i,x=i.Position.X,y=i.Position.Y,ox=left,oy=top}
        end
    end)
    dispatch=function(id)
        if id=="toConfigs" then changeTab(9);return end
        if id=="toAim" then changeTab(1);return end
        if id=="center" then left=nil;top=nil;fit();return end
        if id=="reset" or id=="load" then
            finishDrag();maximized=false
            if id=="reset" then left=nil;top=nil end
        end
        m.action(id)
        if id=="load" or id=="reset" then fit() end
        refresh();render()
    end
    local function change(r,value)
        if r.kind=="slider" then value=bound(math.floor((value-r.lo)/r.step+0.5)*r.step+r.lo,r.lo,r.hi) end
        p[r.id]=value;m.afk=0
        if r.id=="batch" then m.ammo=math.min(m.ammo,p.batch) end
        if r.id=="scale" then maximized=false end
        if r.id=="menuKey" or (r.id=="scale" and not sliding) then fit() end
        if r.id=="map" or r.id=="ban" or r.id=="life" or r.id=="shield" then
            m.say("Se aplicará al comenzar una nueva ronda.")
        end
        refresh();render()
    end
    local function slideAt(i)
        local tr=sliding.bar
        local a=bound((i.Position.X-tr.AbsolutePosition.X)/math.max(1,tr.AbsoluteSize.X),0,1)
        local r=sliding.row
        change(r,r.lo+(r.hi-r.lo)*a)
    end
    finishDrag=function()
        if sliding then
            local resize=sliding.row.id=="scale"
            sliding.page.ScrollingEnabled=true;sliding=nil
            if resize then fit() end
        end
        drag=nil
    end
    on(uis.InputChanged,function(i)
        if drag and matches(drag.input,i) then position(drag.ox+i.Position.X-drag.x,drag.oy+i.Position.Y-drag.y)
        elseif sliding and matches(sliding.input,i) then slideAt(i) end
    end)
    on(uis.InputEnded,function(i)
        if (drag and matches(drag.input,i)) or (sliding and matches(sliding.input,i)) then finishDrag() end
    end)
    on(uis.WindowFocusReleased,function() finishDrag();m.paused=true end)
    on(uis.InputBegan,function(i,used)
        if used or uis:GetFocusedTextBox() then return end
        if i.KeyCode==Enum.KeyCode[menuKeys[p.menuKey]] then minimize()
        elseif i.KeyCode==Enum.KeyCode.Z then dispatch("reset")
        elseif i.KeyCode==Enum.KeyCode.Delete then shutdown() end
    end)
    local oneShot={tossSelf=true,tossBot=true,tossAll=true}
    local rowHeights={check=24,slider=39,option=31,tip=46,actions=31,meter=27,input=33,gauge=21}
    local function makeRow(parent,page,r,y)
        local k=r.kind
        local row=panel(parent,"Row_"..(r.id or k),12,y,294,rowHeights[k])
        row.Size=UDim2.new(1,-24,0,rowHeights[k])
        local a={def=r,frame=row}
        controls[#controls+1]=a
        if k=="check" then
            a.tick=panel(row,"Check",1,5,12,12,deep);corner(a.tick,2)
            a.outline=border(a.tick,edge)
            a.inner=panel(a.tick,"Light",2,2,8,8,accent);corner(a.inner,1)
            a.caption=label(row,"Title",r.label,22,0,266,23,bright,12,false)
            a.caption.Size=UDim2.new(1,-24,0,23)
            if oneShot[r.id] then
                a.tick.Visible=false
                label(row,"Impulse","›",0,0,14,21,bright,18,true,"Center")
            end
            local b=button(row,"Toggle_"..r.id,"",0,0,290,23,function()
                if oneShot[r.id] then
                    m.set(r.id,true);m.set(r.id,false);m.paused=false;a.untilTime=m.time+0.3
                else
                    m.set(r.id,not f[r.id])
                    if f[r.id] and (r.id=="again" or r.id=="hop" or r.id=="rematch") then
                        for _,other in ipairs({"again","hop","rematch"}) do
                            if r.id~=other then m.set(other,false) end
                        end
                    end
                end
                m.say(r.help);refresh();render()
            end,nil,4)
            b.Size=UDim2.fromScale(1,1)
            on(b.MouseEnter,function() if not sliding then m.say(r.help) end end)
        elseif k=="slider" then
            a.caption=label(row,"Title",r.label,1,0,198,19,bright,12)
            a.caption.Size=UDim2.new(1,-78,0,19)
            a.value=label(row,"Value","",0,0,88,19,accent,11,true,"Right")
            a.value.Position=UDim2.new(1,-90,0,0)
            local sub=button(row,"Down_"..r.id,"−",0,17,21,21,function() change(r,p[r.id]-r.step) end,nil,3)
            sub.TextSize=15;sub.TextColor3=muted
            local add=button(row,"Up_"..r.id,"+",0,17,21,21,function() change(r,p[r.id]+r.step) end,nil,3)
            add.Position=UDim2.new(1,-21,0,17);add.TextSize=14;add.TextColor3=muted
            local bg=panel(row,"Track",24,25,244,5,track);bg.Size=UDim2.new(1,-48,0,5);corner(bg,2)
            a.fill=panel(bg,"Fill",0,0,1,5,accent);corner(a.fill,2)
            a.knob=panel(bg,"Thumb",0,-2,7,9,bright,3);corner(a.knob,2)
            local pad=panel(row,"Slider_"..r.id,24,16,244,23,nil,5)
            pad.Size=UDim2.new(1,-48,0,23);pad.Active=true
            on(pad.InputBegan,function(i)
                if validInput(i) and not drag and not sliding then
                    page.ScrollingEnabled=false;sliding={input=i,row=r,bar=pad,page=page}
                    slideAt(i)
                end
            end)
        elseif k=="gauge" then
            a.stat=label(row,"Stat_"..r.id,"",1,-3,106,21,muted,11,true)
            local gauge=panel(row,"Accuracy",107,6,150,4,track)
            gauge.Size=UDim2.new(1,-109,0,4);corner(gauge,2)
            a.level=panel(gauge,"LevelBar",0,0,0,4,accent);corner(a.level,2)
        elseif k=="input" then
            a.caption=label(row,"Title",r.label,1,2,100,27,bright)
            a.edit=box(row,"TextBox","AliasInput",108,3,179,25,track,3)
            a.edit.Size=UDim2.new(1,-109,0,25);corner(a.edit,3)
            a.edit.TextXAlignment=Enum.TextXAlignment.Center
            a.edit.ClearTextOnFocus=false;a.edit.MultiLine=false
            on(a.edit.FocusLost,function()
                if not alive then return end
                p.alias=shortAlias(a.edit.Text)
                a.edit.Text=p.alias
                refresh();render()
            end)
        elseif k=="option" then
            a.caption=label(row,"Title",r.label,1,2,110,27,bright)
            a.option=button(row,"Choose_"..r.id,"",108,3,179,24,function() change(r,p[r.id]%#r.items+1) end,track)
            a.option.Size=UDim2.new(1,-109,0,24)
        elseif k=="tip" then
            a.caption=label(row,"Hint",r.text,1,0,283,45,muted,11)
            a.caption.Size=UDim2.new(1,-3,0,45);a.caption.TextWrapped=true
        elseif k=="meter" then
            a.stat=label(row,"Stat_"..r.id,"",1,0,284,28,muted,11,true)
            a.stat.Size=UDim2.new(1,-2,0,28)
        else
            local n=#r.items
            for i,item in ipairs(r.items) do
                local id=item[1]
                local b=button(row,"Do_"..id,item[2],0,2,80,25,function() dispatch(id) end,track,3)
                b.Position=UDim2.new((i-1)/n,2,0,2);b.Size=UDim2.new(1/n,-4,0,25)
            end
        end
    end
    -- Iconos dibujados en la interfaz para poder cambiar el color sin cargar imágenes.
    local function drawIcon(parent,index)
        local g=panel(parent,"Icon",12,8,18,18,nil,2)
        local strokes,parts={},{}
        local function rect(x,y,w,h,r)
            local o=panel(g,"Outline",x,y,w,h)
            corner(o,r or 1)
            strokes[#strokes+1]=border(o,muted,1.35)
        end
        local function bar(x,y,w,h,angle)
            local o=panel(g,"Line",x,y,w,h,muted)
            o.Rotation=angle or 0
            corner(o,1);parts[#parts+1]=o
        end
        if index==1 then
            rect(3,3,12,12,7);bar(8,0,2,5);bar(8,13,2,5);bar(0,8,5,2);bar(13,8,5,2);bar(8,8,2,2)
        elseif index==2 then
            bar(0,8,18,2,45);bar(0,8,18,2,-45);bar(1,12,6,2,45);bar(11,12,6,2,-45)
        elseif index==3 then
            rect(2,4,14,10,5);rect(6,6,6,6,3)
        elseif index==4 then
            bar(1,5,9,2,50);bar(1,11,9,2,-50);bar(8,5,9,2,50);bar(8,11,9,2,-50)
        elseif index==5 then
            rect(2,2,14,14,7);rect(6,2,6,14,6);bar(2,8,14,2)
        elseif index==6 then
            rect(2,2,14,14,7);bar(4,9,5,2,45);bar(6,8,9,2,-45)
        elseif index==7 then
            rect(3,1,12,12,6);rect(7,5,4,4,2);bar(7,14,4,2,90)
        elseif index==8 then
            rect(1,6,7,7,3);rect(10,6,7,7,3);bar(7,7,4,2)
        elseif index==9 then
            for n,x in ipairs({5,12,7}) do
                local y=n*5-1
                bar(1,y,16,1);bar(x-1,y-2,3,5)
            end
        elseif index==10 then
            rect(6,1,6,6,3);rect(3,10,12,6,3)
        else
            rect(2,2,14,14,7);bar(8,5,2,2);bar(8,9,2,4)
        end
        return {root=g,lines=strokes,fills=parts}
    end
    for i,group in ipairs(groups) do
        local id=i
        local t=button(tabStrip,"Tab_"..group.name,"",0,0,122,32,function() changeTab(id) end,track)
        local caption=label(t,"Caption",group.name:upper(),38,0,86,32,bright,11,true)
        local rule=panel(t,"Current",0,6,3,20,accent,2);corner(rule,2)
        tabItems[i]={b=t,rule=rule,caption=caption,icon=drawIcon(t,i)}
        local page=box(content,"ScrollingFrame","Page_"..group.name,9,36,642,292,nil,3)
        page.ScrollBarThickness=3;page.ScrollingDirection=Enum.ScrollingDirection.Y
        page.ScrollBarImageColor3=accent;page.CanvasSize=px(0,0);page.Visible=i==1
        page.ClipsDescendants=true
        local data={page=page,{},{}}
        scrollRows[i]=data
        for side=1,2 do
            for _,section in ipairs(group[side]) do
                local card=panel(page,"Card_"..section.title,2,3,305,20,inset)
                local out=border(card,edge);corner(card,7)
                local head=label(card,"Section",section.title,13,1,265,30,accent,13,true)
                local bar=panel(card,"SectionRule",12,31,264,1,edge)
                bar.Size=UDim2.new(1,-24,0,1)
                heads[#heads+1]={text=head,card=card,stroke=out}
                local y=36
                for _,r in ipairs(section.rows) do makeRow(card,page,r,y);y=y+rowHeights[r.kind] end
                data[side][#data[side]+1]={o=card,h=y+6}
            end
        end
    end

    local arena=panel(content,"Arena",10,337,640,235,inset,4);corner(arena,9);border(arena,edge)
    local match=label(arena,"Match","",10,0,267,25,accent,11,true)
    local stats=label(arena,"Stats","",265,0,364,25,bright,11,true,"Right")
    local board=panel(arena,"Board",10,25,620,146,deep,3)
    board.ClipsDescendants=true;corner(board,3)
    local function place(o,x,y,w,h)
        o.Position=UDim2.fromScale(x/620,y/146)
        if w then o.Size=UDim2.fromScale(w/620,h/146) end
    end
    for i=1,15 do local v=panel(board,"Column",0,0,1,146,rgb(13,33,32));place(v,i*39,0,1,146) end
    for i=1,4 do local h=panel(board,"Row",0,0,620,1,rgb(13,33,32));place(h,0,i*30,620,1) end
    local wall=panel(board,"Barrier",0,0,4,50,rgb(132,151,154),2);corner(wall,2)
    local function dot(key,size,c,z)
        local o=panel(board,key,0,0,size,size,c,z)
        o.AnchorPoint=Vector2.new(0.5,0.5);corner(o,100)
        return o
    end
    local hero=dot("Hero",15,accent,4);border(hero,bright)
    local mark=label(board,"LocalPlayer","TÚ",0,0,56,14,accent,10,true,"Center",5)
    mark.AnchorPoint=Vector2.new(0.5,0.5)
    local bots,particles={},{}
    for i=1,4 do
        local b=dot("Bot"..i,17,alert,3)
        local circle=dot("Radius"..i,21,deep,2);circle.BackgroundTransparency=1
        local halo=border(circle,muted,1)
        local txt=label(board,"BotName"..i,"",0,0,94,14,bright,10,true,"Center",5)
        txt.AnchorPoint=Vector2.new(0.5,0.5)
        local bar=panel(board,"Health"..i,0,0,30,3,track,6)
        bar.AnchorPoint=Vector2.new(0.5,0.5)
        local fill=panel(bar,"Remaining",0,0,30,3,alert)
        bots[i]={dot=b,bar=bar,fill=fill,halo=halo,circle=circle,txt=txt}
    end
    for i=1,48 do particles[i]=dot("Pulse"..i,5,bright,5);particles[i].Visible=false end
    local ring=dot("Area",50,accent,5);ring.BackgroundTransparency=0.85;border(ring,accent)
    local cursor=dot("Pointer",5,bright,7)
    local sight=border(cursor,accent,1)
    local vline=panel(cursor,"Vertical",-1,0,2,18,accent,2)
    local hline=panel(cursor,"Horizontal",0,-1,18,2,accent,2)
    vline.AnchorPoint=Vector2.new(0.5,0.5);hline.AnchorPoint=Vector2.new(0.5,0.5)
    vline.Position=UDim2.fromScale(0.5,0.5);hline.Position=UDim2.fromScale(0.5,0.5)
    local overlay=label(board,"RoundCaption","",0,0,300,32,bright,13,true,"Center",8)
    overlay.BackgroundTransparency=0.12;overlay.BackgroundColor3=track;corner(overlay,4)
    overlay.AnchorPoint=Vector2.new(0.5,0.5);place(overlay,310,73)
    local field=panel(board,"FieldInput",0,0,620,146,nil,9)
    field.Size=UDim2.fromScale(1,1);field.Active=true
    local function relative(i)
        local x=(i.Position.X-field.AbsolutePosition.X)*620/math.max(1,field.AbsoluteSize.X)
        local y=(i.Position.Y-field.AbsolutePosition.Y)*146/math.max(1,field.AbsoluteSize.Y)
        return x,y
    end
    on(field.InputBegan,function(i)
        if validInput(i) then m.goalX=nil;m.goalY=nil;m.click(relative(i));render() end
    end)
    on(field.InputChanged,function(i)
        if i.UserInputType==Enum.UserInputType.MouseMovement and not drag and not sliding and not f.auto then
            local x,y=relative(i)
            m.goalX=x;m.goalY=y;m.afk=0
        end
    end)
    on(field.MouseLeave,function() m.goalX=nil;m.goalY=nil end)
    local footer=panel(arena,"Commands",8,178,624,27)
    local foot={}
    for i,item in ipairs({{"pause","Jugar"},{"new","Nueva"},{"pulse","Pulso"},{"dash","Dash"},{"spin","Giro"},{"melee","Toque"},{"reload","Recargar"}}) do
        local id=item[1]
        local b=button(footer,"Main_"..id,item[2],0,0,72,25,function() dispatch(id) end,track,2)
        b.Position=UDim2.new((i-1)/7,2,0,0);b.Size=UDim2.new(1/7,-4,0,25)
        foot[i]=b
    end
    local help=label(arena,"Hint","",10,206,620,24,muted,11)
    help.TextWrapped=true

    local function layout()
        local side=compact and 94 or 142
        local main=compact and 411 or 420
        local function set(o,x,y,w,h) o.Position=px(x,y);o.Size=px(w,h) end
        local function responsive(o,x,y,w,h,u,v,a,b)
            if compact then set(o,u,v,a,b) else set(o,x,y,w,h) end
        end
        set(upper,0,0,width,headH)
        set(content,0,headH,width,height-headH)
        set(ui.headerRule,1,headH-1,width-2,1)
        set(ui.bottomRule,1,main,width-2,1)
        responsive(logo,14,0,34,60,8,2,27,36)
        logo.TextSize=compact and 23 or 29
        responsive(ui.title,54,0,106,60,38,2,93,36)
        ui.title.TextSize=compact and 13 or 15
        responsive(ui.alias,176,9,119,24,138,1,102,22)
        ui.alias.TextSize=compact and 11 or 13
        responsive(ui.badge,176,30,119,19,138,20,102,16)
        ui.badge.TextSize=compact and 9 or 10
        responsive(ui.name,315,0,166,60,8,38,112,30)
        ui.name.TextSize=compact and 11 or 13
        ui.omegaL.Visible=not compact;ui.omegaR.Visible=not compact
        responsive(badge,493,0,68,60,244,2,57,36)
        badge.TextSize=compact and 11 or 13
        for _,s in ipairs(ui.cuts) do s.Visible=not compact end
        responsive(grip,0,0,561,60,0,0,309,38)
        local y0=compact and 7 or 16
        set(minus,width-100,y0,27,27)
        set(ui.max,width-68,y0,27,27)
        set(close,width-36,y0,27,27)
        local x=compact and 131 or 571
        for i,k in ipairs(ui.keys) do
            local wide=i==3 or (i==2 and p.menuKey==3)
            local w=wide and 38 or 23
            set(k.button,x,compact and 37 or 15,w+48,30)
            set(k.code,0,4,w,22);set(k.label,w+6,0,42,30)
            x=x+w+48+(compact and 9 or 0)
        end
        set(tabStrip,0,0,side,main)
        set(divider,side,0,1,main)
        for i,v in ipairs(tabItems) do
            set(v.b,compact and 5 or 9,10+(i-1)*34,side-(compact and 10 or 18),32)
            v.icon.root.Visible=not compact
            v.caption.TextSize=compact and 10 or 11
            responsive(v.caption,38,0,86,32,8,0,75,32)
        end
        responsive(ui.live,18,394,6,6,10,394,5,5)
        responsive(ui.fps,30,384,57,26,19,384,63,26)
        count.Visible=not compact
        count.Position=px(79,384)
        local margin=compact and 5 or 9
        local area=width-side-2*margin
        for _,list in ipairs(scrollRows) do
            set(list.page,side+margin,margin,area,main-margin*2)
            local w=compact and area-10 or math.floor((area-20)/2)
            local y,greatest=3,0
            for col=1,2 do
                if not compact then y=3 end
                for _,c in ipairs(list[col]) do
                    set(c.o,3+(compact and 0 or col-1)*(w+10),y,w,c.h)
                    y=y+c.h+10
                end
                greatest=math.max(greatest,y)
            end
            list.page.CanvasSize=px(0,math.max(0,greatest-7))
            local bottom=math.max(0,greatest-7-list.page.Size.Y.Offset)
            list.page.CanvasPosition=Vector2.new(0,bound(list.page.CanvasPosition.Y,0,bottom))
        end
        local ah=height-headH-main-20
        set(arena,10,main+10,width-20,ah)
        if compact then
            set(board,9,42,width-38,118)
            set(match,10,2,width-40,20)
            set(stats,10,20,width-40,20)
            set(footer,6,165,width-32,26)
            set(help,10,192,width-40,ah-194)
        else
            set(board,9,9,541,ah-18)
            set(match,564,5,326,21)
            set(stats,564,24,326,19)
            set(footer,562,46,330,54)
            set(help,564,99,326,31)
        end
        for i,b in ipairs(foot) do
            local n=compact and 7 or (i<=4 and 4 or 3)
            local j=(compact or i<=4) and i-1 or i-5
            b.Position=UDim2.new(j/n,2,0,(not compact and i>4) and 28 or 0)
            b.Size=UDim2.new(1/n,-4,0,24)
            b.TextSize=compact and 10 or 11
        end
        stats.TextXAlignment=Enum.TextXAlignment.Left
        stats.TextSize=11
    end
    fit=function()
        local v=screen.AbsoluteSize
        local sx,sy=math.max(v.X,1),math.max(v.Y,1)
        compact=sx<730 and sx<sy
        width,height,headH=compact and 420 or 920,compact and 726 or 632,compact and 70 or 60
        root.Size=px(width,expanded and height or headH)
        layout()
        minus.Text=expanded and "−" or "+"
        local lim=math.max(0.01,math.min((sx-12)/width,(sy-12)/height))
        local value=maximized and lim or math.min(p.scale/100,lim)
        scale.Scale=value
        position(left or (sx-width*value)*0.5,top or (sy-height*value)*0.5)
    end
    local function refreshTab()
        for i,t in ipairs(tabItems) do
            local active=i==selected
            local col=active and accent or muted
            t.b.BackgroundColor3=accent:Lerp(deep,0.86)
            t.b.BackgroundTransparency=active and 0 or 1
            t.caption.TextColor3=col
            for _,s in ipairs(t.icon.lines) do s.Color=col end
            for _,s in ipairs(t.icon.fills) do s.BackgroundColor3=col end
            t.rule.BackgroundColor3=accent;t.rule.Visible=active
            scrollRows[i].page.Visible=active
            scrollRows[i].page.ScrollBarImageColor3=accent
        end
    end
    local function repaintCheck(a)
        local value=f[a.def.id] or (a.untilTime and a.untilTime>m.time) or false
        a.inner.Visible=value;a.inner.BackgroundColor3=accent
        a.outline.Color=value and accent or edge
        a.caption.TextColor3=value and accent or bright
    end
    refresh=function()
        accent=Color3.fromHSV(p.hue/360,0.56,0.99)
        root.BackgroundTransparency=1-p.opacity/100
        arena.BackgroundTransparency=(100-p.opacity)/100
        line.Color=accent:Lerp(deep,0.44)
        logo.TextColor3=accent;badge.TextColor3=accent
        ui.alias.Text=p.alias
        ui.badge.Text=badges[p.emblem].."   ·   NIV. "..p.level
        ui.omegaL.TextColor3=accent;ui.omegaR.TextColor3=accent
        ui.live.BackgroundColor3=accent
        ui.windowLine.Color=maximized and accent or bright
        ui.keys[2].code.Text=({"K","Ins","Shift R","F6"})[p.menuKey]
        for _,k in ipairs(ui.keys) do
            k.code.TextColor3=accent
            k.code.BackgroundColor3=accent:Lerp(deep,0.86)
        end
        mark.TextColor3=accent;match.TextColor3=accent
        vline.BackgroundColor3=accent;hline.BackgroundColor3=accent
        hero.BackgroundColor3=accent;sight.Color=accent
        for _,h in ipairs(heads) do
            h.card.BackgroundTransparency=1-p.opacity/100
            h.text.TextColor3=accent;h.text.TextSize=p.font+1
            h.stroke.Color=accent:Lerp(inset,0.83)
        end
        local n=0
        for _,a in ipairs(controls) do
            local r=a.def
            if a.caption and r.kind~="tip" then
                a.caption.TextSize=(#r.label>27 or r.kind=="option") and math.min(p.font,13) or p.font
            end
            if r.kind=="check" then
                repaintCheck(a)
                if f[r.id] then n=n+1 end
            elseif r.kind=="slider" then
                local value=p[r.id]
                local alpha=(value-r.lo)/(r.hi-r.lo)
                a.value.Text=tostring(value)..r.suffix
                a.value.TextColor3=accent
                a.fill.BackgroundColor3=accent
                a.fill.Size=UDim2.new(alpha,0,0,5)
                a.knob.Position=UDim2.new(alpha,-3,0,-2)
            elseif r.kind=="input" then
                if not a.edit:IsFocused() then a.edit.Text=p.alias end
            elseif r.kind=="option" then
                a.option.Text="‹   "..r.items[p[r.id]].."   ›"
            end
        end
        count.Text=n.." / 50"
        refreshTab()
    end
    changeTab=function(i)
        finishDrag()
        if selected==i then scrollRows[i].page.CanvasPosition=Vector2.new(0,0) end
        selected=i;refreshTab()
        local notes={
            "Pulsa Jugar o toca una ficha del tablero para empezar.",
            "Activa los controles automáticos en la arena de práctica.",
            "Ajusta los indicadores de las fichas y la barrera.",
            "Prueba el movimiento de la ficha verde en la arena.",
            "Nueva aplica los cambios de mapa y las reglas.",
            "Pulsa Empezar para practicar sin ayudas de puntería.",
            "Los impulsos se aplican al tocar cada botón.",
            "Tu perfil visual solo se muestra dentro de este menú.",
            "Guarda tus ajustes en uno de los tres perfiles de sesión.",
            "Prueba el escudo y la vida de la ficha verde.",
            "Omega Hub   ·   Arena local de práctica"
        }
        m.say(notes[i]);render()
    end
    local phases={won="VICTORIA",lost="FIN DE RONDA",offline="SIMULANDO UN CORTE",lobby="SALA DE ESPERA",idle="PAUSA POR INACTIVIDAD"}
    local function counter(n) return math.floor(n+0.5) end
    local function updateStat(key)
        local h=m.hero
        if key=="identity" then return p.alias.."    ·    "..badges[p.emblem].."    ·    NIV. "..p.level end
        if key=="ratio" or key=="accuracy" then return m.shots>0 and ("Precisión    "..counter(100*m.hits/m.shots).." %") or "Precisión    —" end
        if key=="session" then return "Rondas iniciadas    "..m.turn.."      ·      Victorias    "..m.wins end
        if key=="keys" then return "Z  Reiniciar     "..menuKeys[p.menuKey].."  Menú     Supr  Cerrar" end
        if key=="position" then return string.format("X %d     Y %d     ·     %s",counter(h.x),counter(h.y),m.hidden and "Oculto" or "Visible") end
        if key=="prize" then return "Fichas   "..m.wallet.."     ·     Pendientes   "..m.owed end
        if key=="health" then return "Vida   "..h.health.."     ·     Escudo   "..h.shield end
        if key=="precision" then return "Aciertos   "..m.hits.." / "..m.shots.."      ·      Rondas ganadas   "..m.wins end
        if key=="rates" then return "Nova 15    Eco 22    Lux 28    Axi 185" end
        return ""
    end
    render=function()
        if not alive or not expanded then return end
        local h=m.hero
        wall.BackgroundColor3=f.wall and edge or muted
        place(wall,m.wall-2,m.top,4,m.bottom-m.top)
        place(hero,h.x,h.y)
        hero.BackgroundTransparency=m.hidden and 0.81 or 0
        hero.BackgroundColor3=m.hitCue>0 and alert or accent
        mark.Text=m.hidden and "OCULTO" or "TÚ";place(mark,h.x,math.max(10,h.y-19))
        local chosen=m.pick(true)
        for i,b in ipairs(m.bots) do
            local draw=bots[i]
            local isLive=b.hp>0
            draw.dot.Visible=isLive;draw.bar.Visible=isLive;draw.circle.Visible=isLive;draw.txt.Visible=isLive
            if isLive then
                local color=b.guard and aqua or b.bounce and rgb(200,158,250) or alert
                draw.txt.Text=m.tag(b);draw.txt.TextColor3=color
                draw.dot.BackgroundColor3=b.mark>0 and bright or color
                draw.halo.Color=b==chosen and accent or edge
                draw.halo.Thickness=b==chosen and 2 or 1
                local size=(f.expand and p.radius or 12)*2
                draw.circle.Size=px(size,size);draw.fill.Size=UDim2.new(b.hp/100,0,1,0)
                draw.fill.BackgroundColor3=color
                place(draw.dot,b.x,b.y);place(draw.circle,b.x,b.y)
                place(draw.txt,b.x,math.max(10,b.y-21));place(draw.bar,b.x,math.min(143,b.y+20))
            end
        end
        for i,o in ipairs(particles) do
            local a=m.pulses[i]
            if a then
                local t=math.min(1,a.elapsed/a.life)
                place(o,a.x+(a.goal.x-a.x)*t,a.y+(a.goal.y-a.y)*t)
                o.Visible=true
            elseif o.Visible then o.Visible=false end
        end
        ring.Visible=m.zoneHit>0 or m.special~=nil
        if ring.Visible then
            local pos=m.special or {x=m.zoneX,y=m.zoneY}
            place(ring,pos.x,pos.y,p.burst*2,p.burst*2)
            ring.BackgroundColor3=m.special and alert or accent
        end
        cursor.Visible=m.phase=="play"
        place(cursor,m.aim.x,m.aim.y)
        local size=(m.zoom and p.zone*1.6 or p.zone)
        cursor.Size=p.style==3 and px(size,size) or px(5,5)
        cursor.BackgroundTransparency=p.style==3 and 1 or 0
        vline.Visible=p.style==1;hline.Visible=p.style==1
        vline.Size=px(2,size);hline.Size=px(size,2)
        overlay.Visible=m.phase~="play"
        overlay.Text=phases[m.phase] or ""
        foot[1].Text=m.paused and "Jugar" or m.phase=="idle" and "Seguir" or "Pausa"
        foot[1].BackgroundColor3=accent;foot[1].TextColor3=deep
        foot[7].Text=compact and "Carga" or "Recargar"
        match.Text=string.format("SALA %02d    /    %s    ·    RONDA %02d",m.room,m.maps[m.activeMap]:upper(),m.turn)
        stats.Text=string.format("HP %d    Escudo %d    %s %d/%d    Fichas %d",h.health,h.shield,m.tools[m.tool],m.ammo,p.batch,m.wallet)
        if m.phase=="play" then
            local times={m.cool.shotcd,m.cool.dashcd,m.cool.spincd,m.cool.attackcd}
            local titles={"Pulso","Dash","Giro","Toque"}
            local skips={"shotcd","dashcd","spincd","attackcd"}
            for i=1,4 do
                local t=times[i] or 0
                foot[i+2].Text=(t>0 and not f.allcd and not f[skips[i]]) and string.format("%.1f s",t) or titles[i]
            end
        end
        local status=m.paused and "En pausa. Pulsa Jugar o toca el tablero para empezar." or "Toca la cuadrícula para lanzar un pulso. Perfiles en Configs."
        if m.stun>0 then status="Bots en pausa por destello" end
        if m.reload>0 then status="Recargando…" end
        if m.note>0 then status=m.msg end
        help.Text=status
        for _,a in ipairs(controls) do
            if a.stat then a.stat.Text=updateStat(a.def.id) end
            if a.level then
                a.level.BackgroundColor3=accent
                a.level.Size=UDim2.new(m.shots>0 and bound(m.hits/m.shots,0,1) or 0,0,1,0)
            end
            if a.untilTime and a.untilTime<=m.time then a.untilTime=nil;repaintCheck(a) end
        end
    end
    on(screen:GetPropertyChangedSignal("AbsoluteSize"),function()
        if alive then finishDrag();fit();refresh();render() end
    end)
    local elapsed=0
    on(rs.Heartbeat,function(dt)
        if screen.Parent==nil then retire();return end
        if not alive or not expanded then return end
        ui.delta=ui.delta+dt;ui.frames=ui.frames+1
        if ui.delta>=0.5 then
            ui.fps.Text=counter(ui.frames/ui.delta).." FPS"
            ui.frames=0;ui.delta=0
        end
        elapsed=elapsed+dt
        if elapsed<1/p.fps then return end
        local step=math.min(0.12,elapsed);elapsed=0
        if m.goalX and not f.auto and not m.paused then
            local blend=1-math.exp(-step*(110-p.follow)*0.34)
            m.aim.x=m.aim.x+(m.goalX-m.aim.x)*blend
            m.aim.y=m.aim.y+(m.goalY-m.aim.y)*blend
        end
        m.update(step);render()
    end)
    fit();refresh();render()
end
launchMenu()

