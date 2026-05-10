package com.wxapp.dto;

import java.time.LocalDateTime;
import java.util.List;
import lombok.Data;

@Data
public class MomentVo {
  private Long id;
  private Long userId;
  private String authorNickname;
  private String authorAvatarUrl;
  private String content;
  private List<String> imageUrls;
  private String visibility;
  private LocalDateTime createdAt;
  private List<Long> visibleGroupIds;
}
