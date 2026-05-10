package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.CreateGroupRequest;
import com.wxapp.dto.GroupMemberVo;
import com.wxapp.dto.GroupVo;
import com.wxapp.dto.JoinGroupRequest;
import com.wxapp.dto.InviteCodeVo;
import com.wxapp.dto.RenameGroupRequest;
import com.wxapp.dto.UpdateGroupAvatarRequest;
import com.wxapp.service.GroupService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/groups")
@RequiredArgsConstructor
public class GroupController {
  private final GroupService groupService;

  @PostMapping
  public ApiResult<GroupVo> create(@Valid @RequestBody CreateGroupRequest req) {
    return ApiResult.ok(groupService.createGroup(req));
  }

  @GetMapping("/mine")
  public ApiResult<List<GroupVo>> mine() {
    return ApiResult.ok(groupService.myGroups());
  }

  @GetMapping("/{groupId}")
  public ApiResult<GroupVo> info(@PathVariable Long groupId) {
    return ApiResult.ok(groupService.groupInfo(groupId));
  }

  @GetMapping("/{groupId}/members")
  public ApiResult<List<GroupMemberVo>> members(@PathVariable Long groupId) {
    return ApiResult.ok(groupService.groupMembers(groupId));
  }

  @PutMapping("/{groupId}")
  public ApiResult<GroupVo> rename(@PathVariable Long groupId, @Valid @RequestBody RenameGroupRequest req) {
    return ApiResult.ok(groupService.renameGroup(groupId, req));
  }

  @PutMapping("/{groupId}/avatar")
  public ApiResult<GroupVo> updateAvatar(
      @PathVariable Long groupId, @Valid @RequestBody UpdateGroupAvatarRequest req) {
    return ApiResult.ok(groupService.updateGroupAvatar(groupId, req));
  }

  @PostMapping("/{groupId}/invite-code")
  public ApiResult<InviteCodeVo> invite(@PathVariable Long groupId) {
    return ApiResult.ok(groupService.generateInviteCode(groupId));
  }

  @PostMapping("/join")
  public ApiResult<GroupVo> join(@Valid @RequestBody JoinGroupRequest req) {
    return ApiResult.ok(groupService.joinByInvite(req));
  }

  @DeleteMapping("/{groupId}/leave")
  public ApiResult<Void> leave(@PathVariable Long groupId) {
    groupService.leaveGroup(groupId);
    return ApiResult.ok();
  }
}
