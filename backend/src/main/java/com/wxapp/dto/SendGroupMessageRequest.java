package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Data
public class SendGroupMessageRequest {
  @NotNull private Long groupId;

  @NotBlank private String content;
}
