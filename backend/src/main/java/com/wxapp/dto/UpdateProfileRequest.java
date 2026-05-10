package com.wxapp.dto;

import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class UpdateProfileRequest {
  @Size(max = 64)
  private String nickname;

  @Size(max = 2_000_000)
  private String avatarUrl;
}

