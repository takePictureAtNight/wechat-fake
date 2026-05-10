package com.wxapp.dto;

import jakarta.validation.constraints.NotNull;
import java.util.List;
import lombok.Data;

@Data
public class PostMomentRequest {
  private String content;

  /** 动态图片 URL 列表 */
  private List<String> imageUrls;

  /** ALL, SELF, GROUPS */
  @NotNull private String visibility;

  /** 当 visibility=GROUPS 时必填 */
  private List<Long> visibleGroupIds;
}
