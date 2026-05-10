package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.Data;

/** 用于会话列表/红点的“收件箱事件” */
@Data
public class ChatInboxEventVo {
  /** P:<peerUserId> 或 G:<groupId> */
  private String threadKey;
  private String type; // PRIVATE / GROUP
  private Long peerUserId;
  private Long groupId;
  private String title;
  private String lastContent;
  private LocalDateTime lastTime;
}

