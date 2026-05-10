package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class UpdateGroupAvatarRequest {
  @NotBlank
  @Size(max = 2_000_000)
  private String avatarUrl;
}

