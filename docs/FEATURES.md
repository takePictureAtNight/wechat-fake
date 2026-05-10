# 仿微信应用 — 功能说明与使用指南

本项目包含 **Flutter 客户端**（iOS / Android）、**Spring Boot + MyBatis-Plus 后端**、**MySQL 表结构**，实现类微信的「消息」「朋友圈」「我」三大模块，以及群聊推荐码入群、好友与权限模型。

---

## 一、功能概览

### 1. 客户端（仿微信布局）

| 模块 | 说明 |
|------|------|
| **消息** | 展示私聊与群聊会话列表（含暂无消息的好友与群，便于发起聊天）；进入后与微信类似的左右气泡界面。 |
| **朋友圈** | 时间线展示可见动态；右上角相机进入「发表动态」。 |
| **我** | 绿色顶栏个人区；入口包括：我的群聊、添加好友（同群）、好友申请、通过推荐码加入群聊；**系统管理员**额外可见「系统管理 · 群聊」。 |

### 2. 朋友圈可见范围

发表动态时可选择：

- **所有好友可见（ALL）**：互为好友的用户可在朋友圈看到。
- **仅自己可见（SELF）**：仅发布者本人在时间线中可见。
- **选择的群成员可见（GROUPS）**：仅所选一个或多个群的成员可见（发布者须为对应群成员）。

### 3. 群聊与推荐码

- 用户可**创建群聊**（创建者即为**群主**）。
- **加入群聊的唯一方式**：输入群主生成的**推荐码**（无搜索加群、无扫码以外的其他入口）。
- **推荐码仅群主可生成**；同一推荐码可多人使用（历史记录保存在 `group_invite_code` 表）。

### 4. 好友

- **仅同群成员**可互相发起好友申请；通过后成为好友。
- 好友可**私聊**（非好友无法打开私聊接口）。

### 5. 权限角色

| 角色 | 能力 |
|------|------|
| **普通用户（USER）** | 使用消息、朋友圈、群聊、好友等全部用户功能。 |
| **系统管理员（ADMIN）** | 在「我」中进入管理页：**查看系统内全部群**、**删除任意群**（级联清理群消息、成员、推荐码、动态可见范围关联等）。 |

默认管理员账号由后端首次启动时自动创建（若不存在）：**用户名 `admin`，密码 `admin123`**。请在生产环境修改密码并更换 JWT 密钥（见下文配置）。

---

## 二、数据库与表结构

1. 安装 MySQL 8，创建库并执行脚本：

```bash
mysql -u root -p < sql/init.sql
```

2. 主要表说明：

| 表名 | 说明 |
|------|------|
| `sys_user` | 用户、密码哈希、昵称、角色（USER/ADMIN）。 |
| `chat_group` | 群聊、群主。 |
| `group_member` | 群成员及群内角色（OWNER/MEMBER）。 |
| `group_invite_code` | 推荐码记录（群主生成）。 |
| `friend_link` | 已接受好友关系（`user_a` 恒小于 `user_b` 的有序对，唯一约束）。 |
| `friend_request` | 好友申请状态（PENDING/ACCEPTED/REJECTED）。 |
| `moment` | 朋友圈动态及可见性类型。 |
| `moment_visible_group` | `GROUPS` 类型动态与群的关联。 |
| `chat_message` | 私聊（`receiver_user_id`）或群聊（`group_id`）消息。 |

---

## 三、后端配置与启动

1. 编辑 `backend/src/main/resources/application.yml`：

   - `spring.datasource.url / username / password` 指向你的 MySQL。
   - `wx.jwt.secret`：**生产环境务必改为足够长的随机密钥**（HS256 建议至少 32 字节有效随机内容）。

2. 编译与运行（示例使用项目内 Maven 仓库目录，避免权限问题）：

```bash
cd backend
mvn -Dmaven.repo.local=../.m2 -DskipTests spring-boot:run
```

服务默认端口：**8080**。

### HTTP API 摘要（均需 `Authorization: Bearer <token>`，除登录注册外）

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/api/auth/register` | 注册（角色固定 USER）。 |
| POST | `/api/auth/login` | 登录，返回 JWT。 |
| GET | `/api/me` | 当前用户资料。 |
| POST | `/api/groups` | 创建群（`{ "name": "群名" }`）。 |
| GET | `/api/groups/mine` | 我的群列表。 |
| POST | `/api/groups/join` | 通过推荐码加群（`{ "inviteCode": "XXXX" }`）。 |
| POST | `/api/groups/{groupId}/invite-code` | **群主**生成推荐码。 |
| GET | `/api/friends` | 好友列表。 |
| GET | `/api/friends/suggest` | 可添加的同群成员。 |
| POST | `/api/friends/request/{toUserId}` | 发起好友申请。 |
| GET | `/api/friends/requests/incoming` | 收到的待处理申请。 |
| POST | `/api/friends/requests/{id}/accept` | 接受申请。 |
| POST | `/api/friends/requests/{id}/reject` | 拒绝申请。 |
| GET | `/api/moments/feed` | 朋友圈时间线（按可见性过滤）。 |
| POST | `/api/moments` | 发动态（`content`, `visibility`, 可选 `visibleGroupIds`）。 |
| GET | `/api/chat/threads` | 会话列表。 |
| GET | `/api/chat/private/{userId}` | 与某好友的私聊记录。 |
| POST | `/api/chat/private` | 发送私聊（`receiverUserId`, `content`）。 |
| GET | `/api/chat/group/{groupId}` | 群聊记录。 |
| POST | `/api/chat/group` | 发送群消息（`groupId`, `content`）。 |
| GET | `/api/admin/groups` | **ADMIN** 全部群列表。 |
| DELETE | `/api/admin/groups/{id}` | **ADMIN** 删除群。 |

统一响应格式：`{ "code": 0, "message": "ok", "data": ... }`；`code != 0` 表示业务错误。未登录或 Token 无效时 HTTP **401**。

---

## 四、Flutter 客户端

### 1. 依赖与运行

```bash
cd flutter_app
flutter pub get
flutter run
```

### 2. 连接后端地址

默认在 `lib/api_client.dart` 中：

- **Android 模拟器**：`http://10.0.2.2:8080`
- **iOS 模拟器**：`http://127.0.0.1:8080`

**真机调试**时，请将 `defaultApiBaseUrl()` 改为你电脑的 **局域网 IP**，例如 `http://192.168.1.10:8080`，并保证手机与电脑同一 Wi-Fi。

已开启 Android **明文 HTTP**（`usesCleartextTraffic`）与 iOS **ATS 放宽**（仅便于本地开发），上架前请改为 **HTTPS** 并收紧安全配置。

### 3. 生成 iOS / Android 安装包

```bash
cd flutter_app
flutter build apk --release
flutter build ios --release
```

iOS 需在 Xcode 中配置签名与证书。

---

## 五、推荐验证流程（端到端）

1. 启动 MySQL，执行 `sql/init.sql`；启动后端。
2. 使用 **admin / admin123** 登录 Flutter（或浏览器调登录接口）。
3. admin 创建群 → 在「我的群聊」中为该群**生成推荐码**。
4. 再注册一个普通用户 → 在「我」中**通过推荐码加入群聊**。
5. 普通用户在「添加好友」中向 admin 发申请，admin 在「好友申请」中**接受**。
6. 双方在「消息」中进入私聊发消息；或在群中发群消息。
7. 任一方在「朋友圈」发动态，分别尝试 **ALL / SELF / GROUPS** 验证可见性。
8. 使用 admin 进入「系统管理 · 群聊」验证列表与删除群。

---

## 六、技术栈

- **移动端**：Flutter 3.x，Material 3，仿微信主色与灰底。
- **服务端**：Java 17，Spring Boot 3.2，Spring Security + JWT，MyBatis-Plus，MySQL。
- **安全说明**：当前为演示级实现，生产环境需加强审计日志、限流、HTTPS、密钥托管与密码策略等。

如有扩展需求（例如群聊禁言、消息已读、图片语音、朋友圈点赞评论），可在现有表结构与 API 上迭代。
