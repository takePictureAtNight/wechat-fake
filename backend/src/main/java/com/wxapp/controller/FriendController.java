package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.ApplyFriendCodeRequest;
import com.wxapp.dto.FriendProfileVo;
import com.wxapp.dto.FriendRequestVo;
import com.wxapp.dto.UserBriefVo;
import com.wxapp.service.FriendService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/friends")
@RequiredArgsConstructor
public class FriendController {
  private final FriendService friendService;

  @GetMapping
  public ApiResult<List<UserBriefVo>> list() {
    return ApiResult.ok(friendService.myFriends());
  }

  @GetMapping("/suggest")
  public ApiResult<List<UserBriefVo>> suggest() {
    return ApiResult.ok(friendService.suggestCoMembers());
  }

  @PostMapping("/request/{toUserId}")
  public ApiResult<Void> request(@PathVariable Long toUserId) {
    friendService.sendRequest(toUserId);
    return ApiResult.ok();
  }

  @GetMapping("/profile/{userId}")
  public ApiResult<FriendProfileVo> profile(@PathVariable Long userId) {
    return ApiResult.ok(friendService.profile(userId));
  }

  @GetMapping("/my-code")
  public ApiResult<String> myCode() {
    return ApiResult.ok(friendService.myInviteCode());
  }

  @PostMapping("/request-by-code")
  public ApiResult<Void> requestByCode(@Valid @RequestBody ApplyFriendCodeRequest req) {
    friendService.sendRequestByCode(req.getCode());
    return ApiResult.ok();
  }

  @GetMapping("/requests/incoming")
  public ApiResult<List<FriendRequestVo>> incoming() {
    return ApiResult.ok(friendService.incomingRequests());
  }

  @GetMapping("/requests/recent")
  public ApiResult<List<FriendRequestVo>> recentRequests() {
    return ApiResult.ok(friendService.recentRequestsToMe(50));
  }

  @PostMapping("/requests/{id}/accept")
  public ApiResult<Void> accept(@PathVariable Long id) {
    friendService.accept(id);
    return ApiResult.ok();
  }

  @PostMapping("/requests/{id}/reject")
  public ApiResult<Void> reject(@PathVariable Long id) {
    friendService.reject(id);
    return ApiResult.ok();
  }
}
