package com.wxapp.dto;

import lombok.Data;

@Data
public class MomentActionCountVo {
  private Long momentId;
  private long likeCount;
  private long commentCount;
  private long collectCount;
  private boolean likedByMe;
  private boolean collectedByMe;
}
