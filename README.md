# 多人任务成就助手 · Multi-Quest Achievement Helper

> 给《怪物猎人：荒野》补上那两个总要联机的成就。
> 纯 REFramework 脚本，不联网、不改存档文件、只做一次 `+1` 循环。

[![Platform](https://img.shields.io/badge/platform-Monster%20Hunter%20Wilds-2f6f4e)](#)
[![Loader](https://img.shields.io/badge/loader-REFramework-4a6fa5)](#)
[![Lang](https://img.shields.io/badge/lang-中文%20%7C%20English-brightgreen)](#)

它解决的是一件很具体的小事：**「Hunters United Forever」要求通过多人游戏完成 100 个任务**，而很多人身边根本没有能陪刷 100 场的猎人。这个脚本借游戏自己的计数接口，把 `参加救援` 和 `多人任务完成` 两项各补到 99——再打一场，成就落地。

---

## 目录

- [它做了什么](#它做了什么)
- [前置要求](#前置要求)
- [安装](#安装)
- [使用](#使用)
- [为什么是 99 而不是 100](#为什么是-99-而不是-100)
- [它到底怎么读到数字的](#它到底怎么读到数字的)
- [安全边界](#安全边界)
- [FAQ](#faq)
- [卸载](#卸载)
- [致谢](#致谢)

---

## 它做了什么

游戏里有一张统计表，记录你干过多少事：钓鱼几次、坐骑几次、烤了多少肉、参加了几次救援、和队友一起打完多少场任务。成就判定读的就是这张表。

脚本在 REFramework 的「Script Generated UI」下加一个小面板，两个按钮：

| 按钮 | 行为 |
| --- | --- |
| ① 读取当前数值 | 把 `参加救援` / `多人任务完成` 两项的当前值打印到面板上，不动任何数据 |
| ② 一键补到 99（多人任务 + 参加救援） | 对这两项循环调用游戏自带的 `addCount()`，直到都是 99 |

补完再随便打一场联机任务（发个救援信号，或者进别人房间蹭一局），成就就会在结算时判定。

> 它**不会**把数字设成 100 或 999。原因见 [下面那节](#为什么是-99-而不是-100)，这是踩过坑之后写死的。

---

## 前置要求

| 项目 | 要求 |
| --- | --- |
| 游戏 | Monster Hunter Wilds（Steam / 对应版本均可） |
| 框架 | [REFramework](https://github.com/praydog/REFramework)（带 `dinput8.dll`，能调出 F1 菜单） |
| 游戏版本 | 脚本用到的字段名来自当前版本；大版本更新后若报错，见 FAQ |
| 额外依赖 | **无**。不需要 CatLib，不需要 LUA 插件包，放进去就能跑 |

---

## 安装

1. 确认游戏根目录里有 `dinput8.dll` 和 `reframework\` 文件夹（装了 REFramework 就有）。
2. 把 `MultiQuestAchieveHelper.lua` 放进：

   ```
   MonsterHunterWilds\reframework\autorun\MultiQuestAchieveHelper.lua
   ```

   `autorun` 文件夹不存在就自己建一个。
3. 启动游戏，按 `F1` 打开 REFramework，展开 `Script Generated UI`，找到 **多人与救援计数助手 v1.0**。

就这三步。没有配置文件，没有 `.ini`，没有菜单语言依赖。

---

## 使用

```
=== 多人与救援计数助手 v1.0 ===
状态：就绪
[① 读取当前数值]
[② 一键补到 99（多人任务 + 参加救援）]
提示：补完要去打一场联机任务，成就才判定；打完记得存档
---------------- 读数 ----------------
```

1. 先点 **①**，看面板打印出来的两个数字（比如 `参加救援 = 3` / `多人任务完成 = 7`）。
2. 点 **②**，等状态行出现 `完成：参加救援 3→99、多人任务完成 7→99`。
3. 进游戏，随便完成一场多人任务（救援 / 集会 / 联机都算）。
4. 结算后成就会跳。跳完记得让游戏存一次档。

**建议**：动手前把 `win64_save` 整个文件夹复制一份备份。脚本只做加法、没有减法，补过了只能靠备份回滚。

---

## 为什么是 99 而不是 100

这不是玄学，是实测记录：

| 操作 | 结果 |
| --- | --- |
| 先补到 100，然后打一场多人任务 | 成就**没跳** |
| 补到 99，然后打一场多人任务 | 成就**跳了** |

成就的判定发生在「任务结算 / 回标题 / 存档」这类事件上，脚本在菜单里改完值时，游戏还没重新读一次计数。把数字留在 99，你打的那一场就是压线的那一场，事件和数字刚好对上。

所以脚本里 `TARGET = 99` 是写死的。想自己研究，改这一行就行。

---

## 它到底怎么读到数字的

所有实现都建立在这两个游戏内方法上（脚本注释里也写了，方便你复核）：

```lua
-- app.savedata.cHunterProfileParam
getCount(app.HunterProfileDef.COUNT_TYPE) -> System.Int32   -- 读
addCount(app.HunterProfileDef.COUNT_TYPE) -> System.Void    -- +1（只有加一，没有 set）
```

`COUNT_TYPE` 里跟联机有关的两项：

| 下标 | 成员 | 含义 |
| --- | --- | --- |
| 1 | `GUEST_SOS_QUEST_CLEAR` | 参加救援（进了别人的救援） |
| 2 | `MULTI_QUEST_CLEAR` | 多人任务完成 |

脚本取到 `cHunterProfileParam` 实例后，对这两项循环 `addCount` 直到 99。

顺带说明几个**没走通**的路线，免得后人重踩：

- `cHunterProfileParam` 上**没有 setter**，不能直接写值。
- 内部的 `Int32[]` 计数数组元素在 Lua 里是**盒装指针**，`sdk.to_int64()` 拿到的是地址而不是数值，所以"直接改数组元素"这条路是死的。
- REF 1.5.9.1 没有 `sdk.get_types()`，无法枚举全类型；枚举成员是从方法签名反推出来的。
- `imgui.input_int` 在这个版本的 REF Lua 绑定里不可用，所以面板上全是按钮，没有输入框。

---

## 安全边界

- **不读写存档文件**：所有操作都发生在游戏内存里的统计对象上，走游戏自己的 `addCount()`。不碰 `data001Slot.bin`，不碰校验和。
- **不联网**：脚本不发起任何请求。
- **只加不减**：`addCount` 是 `+1`，所以补的时候天然有上限保护，不会把别人的存档写坏。
- **不自动执行**：必须你在面板上亲手点按钮。
- **会留痕**：出错时把错误原文写进 `reframework\data\achieve_helper_error.json`，方便反馈。

---

## FAQ

**Q：改了会被封吗？**
脚本只调游戏自带的统计接口，不注入、不改可执行文件。联机环境下改的是你自己本地存档里的计数，不广播任何东西。风险由你自评，用前备份。

**Q：点了按钮没反应 / 数字没变？**
先点 ① 看能不能读到数。读不到说明 `cHunterProfileParam` 没取到（通常是还没进存档，请先进一次游戏存档再开面板）。再看 `reframework\data\achieve_helper_error.json` 里的错误原文。

**Q：游戏更新后报错怎么办？**
字段名（`getCount` / `addCount` / `COUNT_TYPE`）由 CAPCOM 维护，大版本更新有概率改名。报错原文在 `achieve_helper_error.json`，把这个文件的内容发到 Issue 就行。

**Q：补到 99 之后打了三场还是不跳？**
确认那三场是**多人**（有真人队友的救援 / 集会任务），单人带 NPC 支援猎人不计入。补完再打一场，然后回标题让游戏存一次档。

**Q：能补更多吗？能减吗？**
`TARGET` 可以改大，但没必要；没有减法，减只能回滚备份。

---

## 卸载

删掉 `reframework\autorun\MultiQuestAchieveHelper.lua` 即可，不留配置。

---

## 致谢

- [REFramework](https://github.com/praydog/REFramework) —— 没有它这一切都无从下手
- [CatLib](https://www.nexusmods.com/monsterhunterwilds/mods/65) —— 本脚本不需要它，但作者 lingsamuel 的 LUA 工具链是同类 mod 的地基
- 所有在评论区里报"100 不跳、99 才跳"的猎人 —— 这条经验是从失败里捞出来的

---

## License

MIT，见 [LICENSE](LICENSE)。拿去改、拿去二次分发都行，出问题别找我。