package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.MomentVo;
import com.wxapp.dto.PostMomentRequest;
import com.wxapp.entity.Moment;
import com.wxapp.entity.MomentVisibleGroup;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.MomentMapper;
import com.wxapp.mapper.MomentVisibleGroupMapper;
import com.wxapp.mapper.SysUserMapper;
import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class MomentService {
  private final MomentMapper momentMapper;
  private final MomentVisibleGroupMapper momentVisibleGroupMapper;
  private final SysUserMapper userMapper;
  private final GroupService groupService;

  public MomentService(
      MomentMapper momentMapper,
      MomentVisibleGroupMapper momentVisibleGroupMapper,
      SysUserMapper userMapper,
      GroupService groupService) {
    this.momentMapper = momentMapper;
    this.momentVisibleGroupMapper = momentVisibleGroupMapper;
    this.userMapper = userMapper;
    this.groupService = groupService;
  }

  @Transactional
  public MomentVo post(PostMomentRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    String v = req.getVisibility().toUpperCase();
    if (!List.of("ALL", "SELF", "GROUPS").contains(v)) {
      throw new BusinessException(400, "visibility 无效");
    }
    if ("GROUPS".equals(v)) {
      if (req.getVisibleGroupIds() == null || req.getVisibleGroupIds().isEmpty()) {
        throw new BusinessException(400, "请选择可见群");
      }
      for (Long gid : req.getVisibleGroupIds()) {
        groupService.requireMember(gid, me);
      }
    }
    Moment m = new Moment();
    m.setUserId(me);
    m.setContent(req.getContent());
    m.setVisibility(v);
    m.setCreatedAt(LocalDateTime.now());
    momentMapper.insert(m);
    if ("GROUPS".equals(v)) {
      for (Long gid : req.getVisibleGroupIds()) {
        MomentVisibleGroup row = new MomentVisibleGroup();
        row.setMomentId(m.getId());
        row.setGroupId(gid);
        momentVisibleGroupMapper.insert(row);
      }
    }
    return toVo(m, me);
  }

  public List<MomentVo> feed() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<Moment> list = momentMapper.listVisibleForUser(me);
    return list.stream().map(m -> toVo(m, me)).collect(Collectors.toList());
  }

  private MomentVo toVo(Moment m, Long viewerIgnored) {
    MomentVo vo = new MomentVo();
    vo.setId(m.getId());
    vo.setUserId(m.getUserId());
    vo.setContent(m.getContent());
    vo.setVisibility(m.getVisibility());
    vo.setCreatedAt(m.getCreatedAt());
    SysUser author = userMapper.selectById(m.getUserId());
    vo.setAuthorNickname(author != null ? author.getNickname() : "");
    if ("GROUPS".equals(m.getVisibility())) {
      List<MomentVisibleGroup> rows =
          momentVisibleGroupMapper.selectList(
              Wrappers.lambdaQuery(MomentVisibleGroup.class)
                  .eq(MomentVisibleGroup::getMomentId, m.getId()));
      vo.setVisibleGroupIds(
          rows.stream().map(MomentVisibleGroup::getGroupId).collect(Collectors.toList()));
    } else {
      vo.setVisibleGroupIds(List.of());
    }
    return vo;
  }
}
