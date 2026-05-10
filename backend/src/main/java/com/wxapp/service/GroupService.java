package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.CreateGroupRequest;
import com.wxapp.dto.GroupMemberVo;
import com.wxapp.dto.GroupVo;
import com.wxapp.dto.JoinGroupRequest;
import com.wxapp.dto.InviteCodeVo;
import com.wxapp.dto.RenameGroupRequest;
import com.wxapp.dto.UpdateGroupAvatarRequest;
import com.wxapp.entity.ChatGroup;
import com.wxapp.entity.GroupInviteCode;
import com.wxapp.entity.GroupMember;
import com.wxapp.mapper.ChatGroupMapper;
import com.wxapp.mapper.GroupInviteCodeMapper;
import com.wxapp.mapper.GroupMemberMapper;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GroupService {
  private static final String CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  private static final SecureRandom RANDOM = new SecureRandom();

  private final ChatGroupMapper chatGroupMapper;
  private final GroupMemberMapper groupMemberMapper;
  private final GroupInviteCodeMapper inviteCodeMapper;
  private final AdminService adminService;

  public GroupService(
      ChatGroupMapper chatGroupMapper,
      GroupMemberMapper groupMemberMapper,
      GroupInviteCodeMapper inviteCodeMapper,
      AdminService adminService) {
    this.chatGroupMapper = chatGroupMapper;
    this.groupMemberMapper = groupMemberMapper;
    this.inviteCodeMapper = inviteCodeMapper;
    this.adminService = adminService;
  }

  @Transactional
  public GroupVo createGroup(CreateGroupRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = new ChatGroup();
    g.setName(req.getName());
    g.setAvatarUrl(req.getAvatarUrl());
    g.setOwnerUserId(me);
    g.setCreatedAt(LocalDateTime.now());
    chatGroupMapper.insert(g);
    GroupMember owner = new GroupMember();
    owner.setGroupId(g.getId());
    owner.setUserId(me);
    owner.setRoleInGroup("OWNER");
    owner.setJoinedAt(LocalDateTime.now());
    groupMemberMapper.insert(owner);
    return toVo(g, me);
  }

  public List<GroupVo> myGroups() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<GroupMember> members =
        groupMemberMapper.selectList(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getUserId, me));
    return members.stream()
        .map(
            gm -> {
              ChatGroup g = chatGroupMapper.selectById(gm.getGroupId());
              return toVo(g, me);
            })
        .collect(Collectors.toList());
  }

  @Transactional
  public InviteCodeVo generateInviteCode(Long groupId) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = chatGroupMapper.selectById(groupId);
    if (g == null) {
      throw new BusinessException(404, "群不存在");
    }
    if (!g.getOwnerUserId().equals(me)) {
      throw new BusinessException(403, "仅群主可生成推荐码");
    }
    String code;
    for (int i = 0; i < 20; i++) {
      code = randomCode(8);
      Long exists =
          inviteCodeMapper.selectCount(
              Wrappers.lambdaQuery(GroupInviteCode.class).eq(GroupInviteCode::getCode, code));
      if (exists == 0) {
        GroupInviteCode row = new GroupInviteCode();
        row.setGroupId(groupId);
        row.setCode(code);
        row.setCreatorUserId(me);
        row.setCreatedAt(LocalDateTime.now());
        inviteCodeMapper.insert(row);
        return new InviteCodeVo(code, groupId, row.getCreatedAt());
      }
    }
    throw new BusinessException(500, "生成推荐码失败，请重试");
  }

  @Transactional
  public GroupVo joinByInvite(JoinGroupRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    GroupInviteCode codeRow =
        inviteCodeMapper.selectOne(
            Wrappers.lambdaQuery(GroupInviteCode.class)
                .eq(GroupInviteCode::getCode, req.getInviteCode().trim().toUpperCase()));
    if (codeRow == null) {
      throw new BusinessException(404, "推荐码无效");
    }
    ChatGroup g = chatGroupMapper.selectById(codeRow.getGroupId());
    if (g == null) {
      throw new BusinessException(404, "群不存在");
    }
    Long cnt =
        groupMemberMapper.selectCount(
            Wrappers.lambdaQuery(GroupMember.class)
                .eq(GroupMember::getGroupId, g.getId())
                .eq(GroupMember::getUserId, me));
    if (cnt > 0) {
      return toVo(g, me);
    }
    GroupMember m = new GroupMember();
    m.setGroupId(g.getId());
    m.setUserId(me);
    m.setRoleInGroup("MEMBER");
    m.setJoinedAt(LocalDateTime.now());
    groupMemberMapper.insert(m);
    return toVo(g, me);
  }

  public ChatGroup requireMember(Long groupId, Long userId) {
    ChatGroup g = chatGroupMapper.selectById(groupId);
    if (g == null) {
      throw new BusinessException(404, "群不存在");
    }
    Long cnt =
        groupMemberMapper.selectCount(
            Wrappers.lambdaQuery(GroupMember.class)
                .eq(GroupMember::getGroupId, groupId)
                .eq(GroupMember::getUserId, userId));
    if (cnt == 0) {
      throw new BusinessException(403, "不在该群内");
    }
    return g;
  }

  public GroupVo groupInfo(Long groupId) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = requireMember(groupId, me);
    return toVo(g, me);
  }

  public List<GroupMemberVo> groupMembers(Long groupId) {
    Long me = SecurityUtil.currentUser().getUserId();
    requireMember(groupId, me);
    return groupMemberMapper.listMembers(groupId);
  }

  @Transactional
  public GroupVo renameGroup(Long groupId, RenameGroupRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = requireMember(groupId, me);
    if (!g.getOwnerUserId().equals(me)) {
      throw new BusinessException(403, "仅群主可修改群名称");
    }
    String name = req.getName().trim();
    if (name.isEmpty()) {
      throw new BusinessException(400, "群名称不能为空");
    }
    g.setName(name);
    chatGroupMapper.updateById(g);
    return toVo(g, me);
  }

  @Transactional
  public GroupVo updateGroupAvatar(Long groupId, UpdateGroupAvatarRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = requireMember(groupId, me);
    if (!g.getOwnerUserId().equals(me)) {
      throw new BusinessException(403, "仅群主可修改群头像");
    }
    g.setAvatarUrl(req.getAvatarUrl());
    chatGroupMapper.updateById(g);
    return toVo(g, me);
  }

  /**
   * 当前用户退出群聊。群主退出时：若仍有其他成员则转让群主；若仅群主一人则解散群。
   */
  @Transactional
  public void leaveGroup(Long groupId) {
    Long me = SecurityUtil.currentUser().getUserId();
    ChatGroup g = requireMember(groupId, me);

    if (!g.getOwnerUserId().equals(me)) {
      groupMemberMapper.delete(
          Wrappers.lambdaQuery(GroupMember.class)
              .eq(GroupMember::getGroupId, groupId)
              .eq(GroupMember::getUserId, me));
      return;
    }

    long memberCount =
        groupMemberMapper.selectCount(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getGroupId, groupId));
    if (memberCount <= 1) {
      adminService.deleteGroup(groupId);
      return;
    }

    List<GroupMember> others =
        groupMemberMapper.selectList(
            Wrappers.lambdaQuery(GroupMember.class)
                .eq(GroupMember::getGroupId, groupId)
                .ne(GroupMember::getUserId, me)
                .orderByAsc(GroupMember::getJoinedAt)
                .last("LIMIT 1"));
    if (others.isEmpty()) {
      adminService.deleteGroup(groupId);
      return;
    }

    Long newOwnerId = others.get(0).getUserId();
    g.setOwnerUserId(newOwnerId);
    chatGroupMapper.updateById(g);
    groupMemberMapper.update(
        null,
        Wrappers.lambdaUpdate(GroupMember.class)
            .eq(GroupMember::getGroupId, groupId)
            .eq(GroupMember::getUserId, newOwnerId)
            .set(GroupMember::getRoleInGroup, "OWNER"));
    groupMemberMapper.delete(
        Wrappers.lambdaQuery(GroupMember.class)
            .eq(GroupMember::getGroupId, groupId)
            .eq(GroupMember::getUserId, me));
  }

  private GroupVo toVo(ChatGroup g, Long me) {
    GroupVo vo = new GroupVo();
    vo.setId(g.getId());
    vo.setName(g.getName());
    vo.setAvatarUrl(g.getAvatarUrl());
    vo.setOwnerUserId(g.getOwnerUserId());
    vo.setIAmOwner(g.getOwnerUserId().equals(me));
    vo.setCreatedAt(g.getCreatedAt());
    return vo;
  }

  private static String randomCode(int len) {
    StringBuilder sb = new StringBuilder(len);
    for (int i = 0; i < len; i++) {
      sb.append(CODE_ALPHABET.charAt(RANDOM.nextInt(CODE_ALPHABET.length())));
    }
    return sb.toString();
  }
}
