package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import com.wxapp.service.AdminService;
import com.wxapp.service.AdminService.AdminGroupRow;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {
  private final AdminService adminService;

  @GetMapping("/groups")
  public ApiResult<List<AdminGroupRow>> groups() {
    return ApiResult.ok(adminService.listAllGroups());
  }

  @DeleteMapping("/groups/{id}")
  public ApiResult<Void> deleteGroup(@PathVariable Long id) {
    adminService.deleteGroup(id);
    return ApiResult.ok();
  }
}
