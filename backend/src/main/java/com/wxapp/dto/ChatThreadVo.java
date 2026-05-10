package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.Data;

@Data
public class ChatThreadVo {
  /** PRIVATE or GROUP */
  private String type;

  private Long peerUserId;
  private String peerNickname;
  private String peerAvatarUrl;

  private Long groupId;
  private String groupName;
  private String groupAvatarUrl;

  private String lastContent;
  private LocalDateTime lastTime;
}
