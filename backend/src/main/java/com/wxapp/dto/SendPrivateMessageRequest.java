package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Data
public class SendPrivateMessageRequest {
  @NotNull private Long receiverUserId;

  @NotBlank private String content;
}
