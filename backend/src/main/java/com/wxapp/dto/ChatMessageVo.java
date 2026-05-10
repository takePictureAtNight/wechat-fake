package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.Data;

@Data
public class ChatMessageVo {
  private Long id;
  private Long senderId;
  private String senderNickname;
  private String senderAvatarUrl;
  private Long receiverUserId;
  private Long groupId;
  private String content;
  private LocalDateTime createdAt;
}

