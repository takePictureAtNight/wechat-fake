package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.Data;

@Data
public class MomentCommentVo {
  private Long id;
  private Long momentId;
  private Long userId;
  private String nickname;
  private String avatarUrl;
  private Long parentId;
  private String content;
  private LocalDateTime createdAt;
}
