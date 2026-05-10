package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class ApplyFriendCodeRequest {
  @NotBlank
  private String code;
}

