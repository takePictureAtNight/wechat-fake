package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.Data;

@Data
public class FriendRequestVo {
  private Long id;
  private Long fromUserId;
  private String fromNickname;
  private String fromUsername;
  private String fromAvatarUrl;
  private Long toUserId;
  private String status;
  private LocalDateTime createdAt;
}
