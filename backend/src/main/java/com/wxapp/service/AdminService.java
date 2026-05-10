package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.entity.ChatGroup;
import com.wxapp.entity.ChatMessage;
import com.wxapp.entity.GroupInviteCode;
import com.wxapp.entity.GroupMember;
import com.wxapp.entity.MomentVisibleGroup;
import com.wxapp.mapper.ChatGroupMapper;
import com.wxapp.mapper.ChatMessageMapper;
import com.wxapp.mapper.GroupInviteCodeMapper;
import com.wxapp.mapper.GroupMemberMapper;
import com.wxapp.mapper.MomentVisibleGroupMapper;
import java.util.List;
import java.util.stream.Collectors;
import lombok.Data;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AdminService {
  private final ChatGroupMapper chatGroupMapper;
  private final GroupMemberMapper groupMemberMapper;
  private final GroupInviteCodeMapper inviteCodeMapper;
  private final ChatMessageMapper chatMessageMapper;
  private final MomentVisibleGroupMapper momentVisibleGroupMapper;

  public AdminService(
      ChatGroupMapper chatGroupMapper,
      GroupMemberMapper groupMemberMapper,
      GroupInviteCodeMapper inviteCodeMapper,
      ChatMessageMapper chatMessageMapper,
      MomentVisibleGroupMapper momentVisibleGroupMapper) {
    this.chatGroupMapper = chatGroupMapper;
    this.groupMemberMapper = groupMemberMapper;
    this.inviteCodeMapper = inviteCodeMapper;
    this.chatMessageMapper = chatMessageMapper;
    this.momentVisibleGroupMapper = momentVisibleGroupMapper;
  }

  public List<AdminGroupRow> listAllGroups() {
    List<ChatGroup> groups = chatGroupMapper.selectList(Wrappers.emptyWrapper());
    return groups.stream().map(this::toRow).collect(Collectors.toList());
  }

  @Transactional
  public void deleteGroup(Long groupId) {
    ChatGroup g = chatGroupMapper.selectById(groupId);
    if (g == null) {
      throw new BusinessException(404, "群不存在");
    }
    chatMessageMapper.delete(
        Wrappers.lambdaQuery(ChatMessage.class).eq(ChatMessage::getGroupId, groupId));
    inviteCodeMapper.delete(
        Wrappers.lambdaQuery(GroupInviteCode.class).eq(GroupInviteCode::getGroupId, groupId));
    groupMemberMapper.delete(
        Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getGroupId, groupId));
    momentVisibleGroupMapper.delete(
        Wrappers.lambdaQuery(MomentVisibleGroup.class)
            .eq(MomentVisibleGroup::getGroupId, groupId));
    chatGroupMapper.deleteById(groupId);
  }

  private AdminGroupRow toRow(ChatGroup g) {
    Long members =
        groupMemberMapper.selectCount(
            Wrappers.lambdaQuery(GroupMember.class).eq(GroupMember::getGroupId, g.getId()));
    AdminGroupRow row = new AdminGroupRow();
    row.setId(g.getId());
    row.setName(g.getName());
    row.setOwnerUserId(g.getOwnerUserId());
    row.setMemberCount(members);
    row.setCreatedAt(g.getCreatedAt());
    return row;
  }

  @Data
  public static class AdminGroupRow {
    private Long id;
    private String name;
    private Long ownerUserId;
    private Long memberCount;
    private java.time.LocalDateTime createdAt;
  }
}
