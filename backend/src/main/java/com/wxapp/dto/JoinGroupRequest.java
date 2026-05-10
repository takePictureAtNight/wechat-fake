package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class JoinGroupRequest {
  @NotBlank private String inviteCode;
}
