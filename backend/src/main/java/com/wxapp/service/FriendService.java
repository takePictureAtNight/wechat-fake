package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.FriendProfileVo;
import com.wxapp.dto.FriendRequestVo;
import com.wxapp.dto.UserBriefVo;
import com.wxapp.entity.FriendLink;
import com.wxapp.entity.FriendRequest;
import com.wxapp.entity.GroupMember;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.FriendLinkMapper;
import com.wxapp.mapper.FriendRequestMapper;
import com.wxapp.mapper.GroupMemberMapper;
import com.wxapp.mapper.SysUserMapper;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class FriendService {
  private final FriendLinkMapper friendLinkMapper;
  private final FriendRequestMapper friendRequestMapper;
  private final GroupMemberMapper groupMemberMapper;
  private final SysUserMapper userMapper;

  public FriendService(
      FriendLinkMapper friendLinkMapper,
      FriendRequestMapper friendRequestMapper,
      GroupMemberMapper groupMemberMapper,
      SysUserMapper userMapper) {
    this.friendLinkMapper = friendLinkMapper;
    this.friendRequestMapper = friendRequestMapper;
    this.groupMemberMapper = groupMemberMapper;
    this.userMapper = userMapper;
  }

  public List<UserBriefVo> myFriends() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<FriendLink> links =
        friendLinkMapper.selectList(
            Wrappers.lambdaQuery(FriendLink.class)
                .and(
                    w ->
                        w.eq(FriendLink::getUserA, me).or().eq(FriendLink::getUserB, me)));
    List<UserBriefVo> out = new ArrayList<>();
    for (FriendLink fl : links) {
      Long other = fl.getUserA().equals(me) ? fl.getUserB() : fl.getUserA();
      SysUser u = userMapper.selectById(other);
      if (u != null) {
        out.add(new UserBriefVo(u.getId(), u.getUsername(), u.getNickname(), u.getAvatarUrl()));
      }
    }
    return out;
  }

  public FriendProfileVo profile(Long userId) {
    Long me = SecurityUtil.currentUser().getUserId();
    SysUser u = userMapper.selectById(userId);
    if (u == null) {
      throw new BusinessException(404, "用户不存在");
    }
    boolean friend = isFriend(me, userId);
    boolean sameGroup = groupMemberMapper.countSharedGroups(me, userId) > 0;
    if (!me.equals(userId) && !friend && !sameGroup) {
      throw new BusinessException(403, "仅可查看同群成员资料");
    }
    FriendProfileVo vo = new FriendProfileVo();
    vo.setUserId(u.getId());
    vo.setUsername(u.getUsername());
    vo.setNickname(u.getNickname());
    vo.setAvatarUrl(u.getAvatarUrl());
    vo.setFriend(friend);
    return vo;
  }

  /** 与我同群、且非本人、且非好友、可发起添加 */
  public List<UserBriefVo> suggestCoMembers() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<GroupMember> myGroups =
        groupMemberMapper.selectList(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getUserId, me));
    Set<Long> groupIds =
        myGroups.stream().map(GroupMember::getGroupId).collect(Collectors.toSet());
    if (groupIds.isEmpty()) {
      return List.of();
    }
    Set<Long> candidateIds = new HashSet<>();
    for (Long gid : groupIds) {
      List<GroupMember> ms =
          groupMemberMapper.selectList(
              Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getGroupId, gid));
      for (GroupMember m : ms) {
        if (!m.getUserId().equals(me)) {
          candidateIds.add(m.getUserId());
        }
      }
    }
    candidateIds.removeIf(uid -> isFriend(me, uid));
    List<UserBriefVo> out = new ArrayList<>();
    for (Long uid : candidateIds) {
      SysUser u = userMapper.selectById(uid);
      if (u != null) {
        out.add(new UserBriefVo(u.getId(), u.getUsername(), u.getNickname(), u.getAvatarUrl()));
      }
    }
    return out;
  }

  @Transactional
  public void sendRequest(Long toUserId) {
    Long me = SecurityUtil.currentUser().getUserId();
    if (toUserId.equals(me)) {
      throw new BusinessException(400, "不能添加自己");
    }
    if (userMapper.selectById(toUserId) == null) {
      throw new BusinessException(404, "用户不存在");
    }
    if (groupMemberMapper.countSharedGroups(me, toUserId) <= 0) {
      throw new BusinessException(403, "仅可与同群成员添加好友");
    }
    if (isFriend(me, toUserId)) {
      throw new BusinessException(400, "已是好友");
    }
    FriendRequest pending =
        friendRequestMapper.selectOne(
            Wrappers.lambdaQuery(FriendRequest.class)
                .eq(FriendRequest::getFromUserId, me)
                .eq(FriendRequest::getToUserId, toUserId)
                .eq(FriendRequest::getStatus, "PENDING"));
    if (pending != null) {
      throw new BusinessException(400, "已发送过申请");
    }
    FriendRequest fr = new FriendRequest();
    fr.setFromUserId(me);
    fr.setToUserId(toUserId);
    fr.setStatus("PENDING");
    fr.setCreatedAt(LocalDateTime.now());
    friendRequestMapper.insert(fr);
  }

  public String myInviteCode() {
    Long me = SecurityUtil.currentUser().getUserId();
    return "F" + me;
  }

  @Transactional
  public void sendRequestByCode(String rawCode) {
    String c = rawCode.trim().toUpperCase();
    if (c.startsWith("F")) {
      c = c.substring(1);
    }
    Long uid;
    try {
      uid = Long.parseLong(c);
    } catch (Exception e) {
      throw new BusinessException(400, "好友邀请码无效");
    }
    sendRequest(uid);
  }

  public List<FriendRequestVo> incomingRequests() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<FriendRequest> list =
        friendRequestMapper.selectList(
            Wrappers.lambdaQuery(FriendRequest.class)
                .eq(FriendRequest::getToUserId, me)
                .eq(FriendRequest::getStatus, "PENDING")
                .orderByDesc(FriendRequest::getCreatedAt));
    return list.stream().map(this::toVo).collect(Collectors.toList());
  }

  /** 「新的朋友」列表：最近收到的申请（含已处理），按时间倒序 */
  public List<FriendRequestVo> recentRequestsToMe(int limit) {
    Long me = SecurityUtil.currentUser().getUserId();
    int lim = Math.min(Math.max(limit, 1), 100);
    List<FriendRequest> list =
        friendRequestMapper.selectList(
            Wrappers.lambdaQuery(FriendRequest.class)
                .eq(FriendRequest::getToUserId, me)
                .orderByDesc(FriendRequest::getCreatedAt)
                .last("LIMIT " + lim));
    return list.stream().map(this::toVo).collect(Collectors.toList());
  }

  @Transactional
  public void accept(Long requestId) {
    Long me = SecurityUtil.currentUser().getUserId();
    FriendRequest fr = friendRequestMapper.selectById(requestId);
    if (fr == null || !"PENDING".equals(fr.getStatus())) {
      throw new BusinessException(404, "申请不存在");
    }
    if (!fr.getToUserId().equals(me)) {
      throw new BusinessException(403, "无权处理该申请");
    }
    fr.setStatus("ACCEPTED");
    friendRequestMapper.updateById(fr);
    insertFriendLink(fr.getFromUserId(), fr.getToUserId());
  }

  @Transactional
  public void reject(Long requestId) {
    Long me = SecurityUtil.currentUser().getUserId();
    FriendRequest fr = friendRequestMapper.selectById(requestId);
    if (fr == null || !"PENDING".equals(fr.getStatus())) {
      throw new BusinessException(404, "申请不存在");
    }
    if (!fr.getToUserId().equals(me)) {
      throw new BusinessException(403, "无权处理该申请");
    }
    fr.setStatus("REJECTED");
    friendRequestMapper.updateById(fr);
  }

  private FriendRequestVo toVo(FriendRequest fr) {
    FriendRequestVo vo = new FriendRequestVo();
    vo.setId(fr.getId());
    vo.setFromUserId(fr.getFromUserId());
    vo.setToUserId(fr.getToUserId());
    vo.setStatus(fr.getStatus());
    vo.setCreatedAt(fr.getCreatedAt());
    SysUser from = userMapper.selectById(fr.getFromUserId());
    vo.setFromNickname(from != null ? from.getNickname() : "");
    vo.setFromUsername(from != null ? from.getUsername() : "");
    vo.setFromAvatarUrl(from != null ? from.getAvatarUrl() : null);
    return vo;
  }

  private boolean isFriend(Long u1, Long u2) {
    long a = Math.min(u1, u2);
    long b = Math.max(u1, u2);
    return friendLinkMapper.selectCount(
            Wrappers.lambdaQuery(FriendLink.class)
                .eq(FriendLink::getUserA, a)
                .eq(FriendLink::getUserB, b))
        > 0;
  }

  private void insertFriendLink(Long u1, Long u2) {
    long a = Math.min(u1, u2);
    long b = Math.max(u1, u2);
    if (friendLinkMapper.selectCount(
            Wrappers.lambdaQuery(FriendLink.class)
                .eq(FriendLink::getUserA, a)
                .eq(FriendLink::getUserB, b))
        > 0) {
      return;
    }
    FriendLink fl = new FriendLink();
    fl.setUserA(a);
    fl.setUserB(b);
    fl.setCreatedAt(LocalDateTime.now());
    friendLinkMapper.insert(fl);
  }
}
