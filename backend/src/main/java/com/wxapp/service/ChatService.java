package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.ChatInboxEventVo;
import com.wxapp.dto.ChatMessageVo;
import com.wxapp.dto.ChatThreadVo;
import com.wxapp.entity.ChatMessage;
import com.wxapp.entity.ChatGroup;
import com.wxapp.entity.FriendLink;
import com.wxapp.entity.GroupMember;
import com.wxapp.mapper.ChatGroupMapper;
import com.wxapp.mapper.ChatMessageMapper;
import com.wxapp.mapper.FriendLinkMapper;
import com.wxapp.mapper.GroupMemberMapper;
import com.wxapp.mapper.SysUserMapper;
import com.wxapp.entity.SysUser;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ChatService {
  private final ChatMessageMapper messageMapper;
  private final FriendLinkMapper friendLinkMapper;
  private final GroupMemberMapper groupMemberMapper;
  private final ChatGroupMapper chatGroupMapper;
  private final SysUserMapper userMapper;
  private final SimpMessagingTemplate messagingTemplate;

  public ChatService(
      ChatMessageMapper messageMapper,
      FriendLinkMapper friendLinkMapper,
      GroupMemberMapper groupMemberMapper,
      ChatGroupMapper chatGroupMapper,
      SysUserMapper userMapper,
      SimpMessagingTemplate messagingTemplate) {
    this.messageMapper = messageMapper;
    this.friendLinkMapper = friendLinkMapper;
    this.groupMemberMapper = groupMemberMapper;
    this.chatGroupMapper = chatGroupMapper;
    this.userMapper = userMapper;
    this.messagingTemplate = messagingTemplate;
  }

  @Transactional
  public ChatMessage sendPrivate(Long receiverUserId, String content) {
    Long me = SecurityUtil.currentUser().getUserId();
    if (receiverUserId.equals(me)) {
      throw new BusinessException(400, "不能给自己发消息");
    }
    requireFriend(me, receiverUserId);
    ChatMessage msg = new ChatMessage();
    msg.setSenderId(me);
    msg.setReceiverUserId(receiverUserId);
    msg.setGroupId(null);
    msg.setContent(content);
    msg.setCreatedAt(LocalDateTime.now());
    messageMapper.insert(msg);
    pushPrivate(msg);
    return msg;
  }

  @Transactional
  public ChatMessage sendGroup(Long groupId, String content) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireGroupMember(groupId, me);
    ChatMessage msg = new ChatMessage();
    msg.setSenderId(me);
    msg.setReceiverUserId(null);
    msg.setGroupId(groupId);
    msg.setContent(content);
    msg.setCreatedAt(LocalDateTime.now());
    messageMapper.insert(msg);
    pushGroup(msg);
    return msg;
  }

  public List<ChatMessage> listPrivate(Long otherUserId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireFriend(me, otherUserId);
    return messageMapper.selectList(
        Wrappers.lambdaQuery(ChatMessage.class)
            .isNull(ChatMessage::getGroupId)
            .and(
                w ->
                    w.and(
                            x ->
                                x.eq(ChatMessage::getSenderId, me)
                                    .eq(ChatMessage::getReceiverUserId, otherUserId))
                        .or(
                            x ->
                                x.eq(ChatMessage::getSenderId, otherUserId)
                                    .eq(ChatMessage::getReceiverUserId, me)))
            .orderByAsc(ChatMessage::getCreatedAt));
  }

  public List<ChatMessage> listGroup(Long groupId) {
    Long me = SecurityUtil.currentUser().getUserId();
    GroupMember gm =
        groupMemberMapper.selectOne(
            Wrappers.lambdaQuery(GroupMember.class)
                .eq(GroupMember::getGroupId, groupId)
                .eq(GroupMember::getUserId, me)
                .last("LIMIT 1"));
    if (gm == null) {
      throw new BusinessException(403, "不在该群内");
    }
    LocalDateTime joinedAt = gm.getJoinedAt();
    return messageMapper.selectList(
        Wrappers.lambdaQuery(ChatMessage.class)
            .eq(ChatMessage::getGroupId, groupId)
            .ge(joinedAt != null, ChatMessage::getCreatedAt, joinedAt)
            .orderByAsc(ChatMessage::getCreatedAt));
  }

  public List<ChatMessageVo> listPrivateVo(Long otherUserId) {
    return toVoList(listPrivate(otherUserId));
  }

  public List<ChatMessageVo> listGroupVo(Long groupId) {
    return toVoList(listGroup(groupId));
  }

  /** 会话列表：包含无消息的好友/群，便于发起聊天 */
  public List<ChatThreadVo> threads() {
    Long me = SecurityUtil.currentUser().getUserId();
    Map<String, ChatThreadVo> map = new HashMap<>();

    List<FriendLink> friends =
        friendLinkMapper.selectList(
            Wrappers.lambdaQuery(FriendLink.class)
                .and(
                    w ->
                        w.eq(FriendLink::getUserA, me).or().eq(FriendLink::getUserB, me)));
    for (FriendLink fl : friends) {
      Long peer = fl.getUserA().equals(me) ? fl.getUserB() : fl.getUserA();
      ChatMessage last =
          messageMapper.selectOne(
              Wrappers.lambdaQuery(ChatMessage.class)
                  .isNull(ChatMessage::getGroupId)
                  .and(
                      w ->
                          w.and(
                                  x ->
                                      x.eq(ChatMessage::getSenderId, me)
                                          .eq(ChatMessage::getReceiverUserId, peer))
                              .or(
                                  x ->
                                      x.eq(ChatMessage::getSenderId, peer)
                                          .eq(ChatMessage::getReceiverUserId, me)))
                  .orderByDesc(ChatMessage::getCreatedAt)
                  .last("LIMIT 1"));
      ChatThreadVo vo = new ChatThreadVo();
      vo.setType("PRIVATE");
      vo.setPeerUserId(peer);
      vo.setPeerNickname(nickname(peer));
      SysUser peerUser = userMapper.selectById(peer);
      vo.setPeerAvatarUrl(peerUser != null ? peerUser.getAvatarUrl() : null);
      vo.setLastContent(last != null ? last.getContent() : "");
      vo.setLastTime(last != null ? last.getCreatedAt() : LocalDateTime.of(2000, 1, 1, 0, 0));
      map.put("P:" + peer, vo);
    }

    List<GroupMember> myGroups =
        groupMemberMapper.selectList(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getUserId, me));
    for (GroupMember gm : myGroups) {
      Long gid = gm.getGroupId();
      ChatMessage last =
          messageMapper.selectOne(
              Wrappers.lambdaQuery(ChatMessage.class)
                  .eq(ChatMessage::getGroupId, gid)
                  .orderByDesc(ChatMessage::getCreatedAt)
                  .last("LIMIT 1"));
      ChatGroup g = chatGroupMapper.selectById(gid);
      ChatThreadVo vo = new ChatThreadVo();
      vo.setType("GROUP");
      vo.setGroupId(gid);
      vo.setGroupName(g != null ? g.getName() : "");
      vo.setGroupAvatarUrl(g != null ? g.getAvatarUrl() : null);
      vo.setLastContent(last != null ? last.getContent() : "");
      vo.setLastTime(last != null ? last.getCreatedAt() : LocalDateTime.of(2000, 1, 1, 0, 0));
      map.put("G:" + gid, vo);
    }

    return map.values().stream()
        .sorted(Comparator.comparing(ChatThreadVo::getLastTime).reversed())
        .collect(Collectors.toList());
  }

  private void requireFriend(Long u1, Long u2) {
    long a = Math.min(u1, u2);
    long b = Math.max(u1, u2);
    Long cnt =
        friendLinkMapper.selectCount(
            Wrappers.lambdaQuery(FriendLink.class)
                .eq(FriendLink::getUserA, a)
                .eq(FriendLink::getUserB, b));
    if (cnt == 0) {
      throw new BusinessException(403, "非好友不能私聊");
    }
  }

  private void requireGroupMember(Long groupId, Long userId) {
    Long cnt =
        groupMemberMapper.selectCount(
            Wrappers.lambdaQuery(GroupMember.class)
                .eq(GroupMember::getGroupId, groupId)
                .eq(GroupMember::getUserId, userId));
    if (cnt == 0) {
      throw new BusinessException(403, "不在该群内");
    }
  }

  private String nickname(Long userId) {
    SysUser u = userMapper.selectById(userId);
    return u != null ? u.getNickname() : "";
  }

  private SysUser user(Long userId) {
    return userMapper.selectById(userId);
  }

  private List<ChatMessageVo> toVoList(List<ChatMessage> list) {
    if (list == null || list.isEmpty()) return List.of();
    Set<Long> ids = new HashSet<>();
    for (ChatMessage m : list) {
      if (m.getSenderId() != null) ids.add(m.getSenderId());
    }
    Map<Long, SysUser> users = new HashMap<>();
    if (!ids.isEmpty()) {
      for (SysUser u : userMapper.selectBatchIds(new ArrayList<>(ids))) {
        users.put(u.getId(), u);
      }
    }
    List<ChatMessageVo> out = new ArrayList<>(list.size());
    for (ChatMessage m : list) {
      ChatMessageVo vo = new ChatMessageVo();
      vo.setId(m.getId());
      vo.setSenderId(m.getSenderId());
      SysUser su = m.getSenderId() == null ? null : users.get(m.getSenderId());
      vo.setSenderNickname(su != null ? su.getNickname() : "");
      vo.setSenderAvatarUrl(su != null ? su.getAvatarUrl() : null);
      vo.setReceiverUserId(m.getReceiverUserId());
      vo.setGroupId(m.getGroupId());
      vo.setContent(m.getContent());
      vo.setCreatedAt(m.getCreatedAt());
      out.add(vo);
    }
    return out;
  }

  private void pushPrivate(ChatMessage msg) {
    SysUser sender = user(msg.getSenderId());
    ChatMessageVo vo = toVoList(List.of(msg)).get(0);
    // 消息实时推送：双方 inbox + 接收方私聊通道
    Long me = msg.getSenderId();
    Long peer = msg.getReceiverUserId();
    if (peer == null) return;

    messagingTemplate.convertAndSend("/topic/private/" + peer, vo);
    messagingTemplate.convertAndSend("/topic/private/" + me, vo);

    ChatInboxEventVo e1 = new ChatInboxEventVo();
    e1.setType("PRIVATE");
    e1.setThreadKey("P:" + me);
    e1.setPeerUserId(me);
    e1.setTitle(sender != null ? sender.getNickname() : "");
    e1.setLastContent(msg.getContent());
    e1.setLastTime(msg.getCreatedAt());
    messagingTemplate.convertAndSend("/topic/inbox/" + peer, e1);

    // 自己端也更新列表（多端）
    ChatInboxEventVo e2 = new ChatInboxEventVo();
    e2.setType("PRIVATE");
    e2.setThreadKey("P:" + peer);
    e2.setPeerUserId(peer);
    e2.setTitle(nickname(peer));
    e2.setLastContent(msg.getContent());
    e2.setLastTime(msg.getCreatedAt());
    messagingTemplate.convertAndSend("/topic/inbox/" + me, e2);
  }

  private void pushGroup(ChatMessage msg) {
    Long gid = msg.getGroupId();
    if (gid == null) return;
    ChatMessageVo vo = toVoList(List.of(msg)).get(0);
    // 群聊天实时通道：打开群聊页时订阅
    messagingTemplate.convertAndSend("/topic/group/" + gid, vo);

    ChatGroup g = chatGroupMapper.selectById(gid);
    String title = g != null ? g.getName() : "";

    // 给每个群成员发 inbox 事件，用于会话列表刷新/红点
    List<GroupMember> members =
        groupMemberMapper.selectList(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getGroupId, gid));
    for (GroupMember gm : members) {
      Long uid = gm.getUserId();
      if (uid == null) continue;
      ChatInboxEventVo e = new ChatInboxEventVo();
      e.setType("GROUP");
      e.setThreadKey("G:" + gid);
      e.setGroupId(gid);
      e.setTitle(title);
      e.setLastContent(msg.getContent());
      e.setLastTime(msg.getCreatedAt());
      messagingTemplate.convertAndSend("/topic/inbox/" + uid, e);
    }
  }
}
