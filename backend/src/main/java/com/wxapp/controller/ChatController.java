package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.dto.ChatMessageVo;
import com.wxapp.dto.ChatThreadVo;
import com.wxapp.dto.SendGroupMessageRequest;
import com.wxapp.dto.SendPrivateMessageRequest;
import com.wxapp.entity.ChatMessage;
import com.wxapp.service.ChatService;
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
@RequestMapping("/api/chat")
@RequiredArgsConstructor
public class ChatController {
  private final ChatService chatService;

  @GetMapping("/threads")
  public ApiResult<List<ChatThreadVo>> threads() {
    return ApiResult.ok(chatService.threads());
  }

  @GetMapping("/private/{otherUserId}")
  public ApiResult<List<ChatMessageVo>> privateMessages(@PathVariable Long otherUserId) {
    return ApiResult.ok(chatService.listPrivateVo(otherUserId));
  }

  @GetMapping("/group/{groupId}")
  public ApiResult<List<ChatMessageVo>> groupMessages(@PathVariable Long groupId) {
    return ApiResult.ok(chatService.listGroupVo(groupId));
  }

  @PostMapping("/private")
  public ApiResult<ChatMessage> sendPrivate(@Valid @RequestBody SendPrivateMessageRequest req) {
    return ApiResult.ok(
        chatService.sendPrivate(req.getReceiverUserId(), req.getContent()));
  }

  @PostMapping("/group")
  public ApiResult<ChatMessage> sendGroup(@Valid @RequestBody SendGroupMessageRequest req) {
    return ApiResult.ok(chatService.sendGroup(req.getGroupId(), req.getContent()));
  }
}
