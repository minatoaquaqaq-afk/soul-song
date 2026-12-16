extends RefCounted

const FORMS = ["fire","shadow","chain","ice","arc"]
const HUES = {"fire":Color("ff9355"),"shadow":Color("d299fa"),"chain":Color("9da8ff"),"ice":Color("67eaf6"),"arc":Color("fbfcfa"),"":Color.TRANSPARENT}
const SOULS = {"car":"阿草", "knight":"珈乐", "bird":"贝拉", "whale":"乃琳", "fish":"向晚", "beast":"嘉然"}
const CHARM = ["","初级回能","高级回能","受伤回能","格挡回能","初级临时血量","高级临时血量","初级攻击速度","高级攻击速度","移动速度","冲刺","初级攻击范围","高级攻击范围","初级回血","高级回血","脱战回血","金币拾取","低血量增益","临时血量","临时攻击","临时金币","剑气回能","剑气强化","影刃回能","影刃强化","闪电链回能","闪电链强化","冲击波回能","冲击波强化","冰风暴回能","冰风暴强化"]
const BLUE := [1,3,4,5,7,9,11,13,16,17]
const DESCR := ["","有效攻击多回 5 点能量","有效攻击多回 9 点能量","受击回复 15 点能量","消弹再回 12 点能量","休息后获得 1 格护盾","休息后获得 2 格护盾","挥击速度提高 15%","挥击速度提高 27%","移动更快","冲刺时免伤","近战距离增加 30","近战距离增加 53","治疗少消耗 6 点","治疗一次回复 2 格","脱战 12 秒恢复 1 格","击败敌人多得 5 金币","剩 2 格生命时伤害 +1","每清一场封锁战补 1 格盾","击败敌人后 8 秒攻击 +1","击败敌人时加倍掉落金币","烈焰斩击杀回能","火焰剑气可穿透敌人","影刃一击击杀回能","冲刺无敌并强化下一击","每次标记新敌人回复能量","碎月飞行无敌，可锁定敌人","每次波及敌人回复能量","下砸无敌并增强下一波","召唤物击杀回复能量","形态结束时冰灵爆发"]
const NAMES = {"blade":"帷幕之末 · 残缺","soul":"魂灵跳","dash":"冲刺","light":"萤火灯笼","wall":"攀墙","song":"回声","moonstep":"碎月","cat":"白猫","dive":"潜水","slam":"下砸","swim":"水中冲刺","dream":"梦剑","double":"二段跳","fire":"烈焰斩","shadow":"影刃","chain":"闪电链","ice":"冰风暴","arc":"奥术冲击波","hp":"生命花瓣","mp":"能量蝶翼","blue":"蓝色槽位","purple":"紫色槽位","blue_plus":"护符扩容碎片","ore":"重铸矿石","coin":"旧城金币","lore":"回响的魂石","memory1":"记忆 · 歌声","memory2":"记忆 · 舞蹈","memory3":"记忆 · 队友","memory4":"记忆 · 我们","four":"四人重逢","lit":"教堂魂灯","short":"教堂内的捷径","sky":"飞艇航线","car":"守灯人获救","moto":"阴翳机车","ship_open":"唤醒珈乐或贝拉","memories":"四段记忆","ready":"六区均已迁离"}
const TIPS = {"blade":"J 挥击。裂纹会告诉你，什么可以打破。","soul":"按住 K 向上跳穿光纹，试试教堂右侧的那一层。","dash":"左 Shift 快速冲刺，穿过疾风之门。","light":"感光花会被点亮，海底视野也更开阔。","wall":"贴住墙壁按住方向和 W 攀爬，再按 K 蹬墙。","song":"靠近回声之门按 Z 歌唱。","moonstep":"按 Q 向前跃出，借月光跨越断口。","cat":"按 N 化为白猫，再按一次还原。","dive":"深水中按 K 上浮，松开下沉。","slam":"空中按 H 下砸，震开地面封印。","swim":"深水里按左 Shift 破开逆流。","dream":"按 U 唤醒记忆，开启梦境通道。","double":"腾空后再按一次 K 跳得更高。","hp":"每两片增加一格生命上限。","mp":"能量上限增加 10 点。","ore":"教堂点灯后可找阿草重铸。","blue_plus":"收集三片，增加一个蓝色槽位。"}

var s:Dictionary

func _init() -> void:
    s={"schema":1,"flags":{},"visited":{},"taken":{},"ways":[],"charms":[],"worn":[],"forms":[],"active":"","blue":1,"purple":1,"blue_plus":0,"hp":5,"max_hp":5,"shield":0,"petals":0,"max_mp":100,"energy":0.0,"gold":0,"ore":0,"power":1,"camp":"1-1","room":"1-1","time":0.0,"deaths":0,"notes":[],"cleansed":[]}

func has(id:String)->bool: return s.flags.has(id)
func gear(id:int)->bool: return id in s.worn
func mark(id:String)->void:
    if not id.is_empty(): s.flags[id]=true

func refresh() -> void:
    if has("knight") or has("bird"): mark("ship_open")
    if has("knight") and has("bird") and has("whale") and has("fish"): mark("four")
    if has("memory1") and has("memory2") and has("memory3") and has("memory4"): mark("memories")
    if s.cleansed.size()==6: mark("ready")

func title(id:String) -> String:
    if id.begins_with("c") and id.substr(1).is_valid_int():
        return CHARM[int(id.substr(1))]+"护符"
    return NAMES.get(id,id)

func hint(id:String) -> String:
    if id.begins_with("c") and id.substr(1).is_valid_int():
        return DESCR[int(id.substr(1))]+"。按 I 查看和装配。"
    if id in FORMS:
        return "按 L 切换形态，满能时按 R 开启，再按一次结束。"
    return TIPS.get(id,"已收入行囊。")

func gain(id:String,key:String)->bool:
    if s.taken.has(key): return false
    s.taken[key]=true
    if id.begins_with("c") and id.substr(1).is_valid_int():
        var n:=int(id.substr(1))
        if n not in s.charms:
            s.charms.append(n)
            s.charms.sort()
    match id:
        "hp":
            s.petals+=1
            if s.petals%2==0 and s.max_hp<9:
                s.max_hp+=1
                s.hp=s.max_hp
        "mp": s.max_mp+=10
        "ore": s.ore+=1
        "coin": s.gold+=35
        "blue": s.blue+=1
        "purple": s.purple+=1
        "blue_plus":
            s.blue_plus+=1
            if s.blue_plus%3==0: s.blue+=1
        "lore": s.notes.append(s.room)
    if id in FORMS and id not in s.forms:
        s.forms.append(id)
        s.active=id
    mark(id)
    refresh()
    return true

func toggle(n:int)->String:
    if n not in s.charms: return "未收集"
    if gear(n):
        s.worn.erase(n)
        return "已卸下"
    if n>=21:
        var base:String = ["fire","shadow","chain","arc","ice"][floori((n-21)/2.0)]
        if not has(base): return "尚未获得"+title(base)
    var used:=0
    for c in s.worn:
        if (c in BLUE)==(n in BLUE): used+=1
    if used>=(s.blue if n in BLUE else s.purple): return "同色槽位已满，先卸下一枚"
    s.worn.append(n)
    return "已装备"

func rest() -> void:
    s.hp=s.max_hp
    s.shield=(1 if gear(5) else 0)+(2 if gear(6) else 0)
    s.camp=s.room
    if s.room not in s.ways: s.ways.append(s.room)

func charge(n:float)->void:
    s.energy=clampf(s.energy+n,0,s.max_mp)

func goal()->String:
    if not has("blade"): return "沿左侧台阶寻找微光"
    if s.room=="1-1" and not has("breach"): return "挥击右方的裂门"
    if s.room=="1-1":return "走出防空洞，沿透光井向上"
    if s.room=="1-5" and not has("soul"):return "从长街中央的梯子往下走，进入祭祀场"
    if s.room=="1-7" and not has("soul"):return "在祭祀场的地面拾取微光"
    if not has("soul"): return "从守灯路口向右，去传火祭祀场"
    if not has("short"): return "跳穿光纹，进入右侧教堂"
    if not has("leaving") and not has("c1"): return "返回守灯路口，跳穿头顶的光纹"
    if not has("leaving"): return "回到阿草身旁，向左去旧城"
    if s.room=="1-21" and not has("car"):return "在左边护住阿草，战胜越野"
    if not has("moto"): return "沿落鸦巷向上，穿过商场寻找阿草"
    if not has("car"): return "赶往末班车站，救下阿草"
    if not has("lit"): return "回五像教堂，和阿草点亮魂灯"
    var region:=int(s.room.get_slice("-",0))
    if region in [2,3] and not has("knight"):
        if not has("light"):return "烛窗镇上方，寻找萤火灯室"
        if not has("dash"):return "从感光花庭往右进城，在风门内庭学习冲刺"
        if not has("song"):return "从轮值哨所往右，长明烛厅上方有歌声"
        return "从回声穹顶向上，穿过合唱席，进入三誓大厅"
    if region==4 and not has("bird"):
        if not has("wall"):return "从月沙渡口往下，在攀岩场练习爬墙"
        if not has("moonstep"):return "沿工房上方的内塔向上，爬过望月驿"
        return "从雷光塔尖往下，跃入月蚀之巢"
    if region==5 and not has("whale"):
        if not has("cat"):return "从雪爪岔路往上，找到猫眼泉"
        return "从黑云画廊往上，穿过艺术馆向左行"
    if region==6 and not has("fish"):
        if not has("dive"):return "潮汐渔村上面的码头有位潜水员"
        if not has("slam"):return "往右穿过旧潜水钟，去沉锚井"
        if not has("swim"):return "从珊瑚暗门下砸，在喷口学习水中冲刺"
        return "逆流穿过信号站，往左，在候灯处下潜"
    if not has("ship_open"): return "从教堂下行或车站右行，唤醒贝拉或珈乐"
    if not has("sky"): return "从飞艇泊台向上，登上飞艇"
    if not has("four"):
        var names:=PackedStringArray()
        for name in ["knight","bird","whale","fish"]:
            if not has(name): names.append(SOULS[name])
        return "仍在沉睡的人　"+"、".join(names)
    if not has("beast"):
        if not has("dream"): return "透光井下方，前往四季树庭"
        return "寻找四段记忆，前往年轮深处" if not has("memories") else "四季交会处下方，找到嘉然"
    if not has("ready"):
        var missing:=PackedStringArray()
        for b in SOULS:
            if b not in s.cleansed:missing.append(SOULS[b])
        return "回访首领旧地　还要接"+"、".join(missing)
    return "从飞艇向上，带大家回家"
