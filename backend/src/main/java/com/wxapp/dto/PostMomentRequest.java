package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;
import lombok.Data;

@Data
public class PostMomentRequest {
  @NotBlank private String content;

  /** ALL, SELF, GROUPS */
  @NotNull private String visibility;

  /** 当 visibility=GROUPS 时必填 */
  private List<Long> visibleGroupIds;
}
