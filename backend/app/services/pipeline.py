from abc import ABC, abstractmethod
from collections.abc import Sequence

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.contracts import PipelineInput, RecognitionDomain, UnifiedResult


class PipelineMetadata(BaseModel):
    model_config = ConfigDict(extra="forbid")

    pipeline_id: str = Field(min_length=1)
    supported_domains: list[RecognitionDomain]
    version: str = Field(min_length=1)


class BasePipeline(ABC):
    @property
    @abstractmethod
    def metadata(self) -> PipelineMetadata:
        pass

    @abstractmethod
    def recognize(self, pipeline_input: PipelineInput) -> UnifiedResult:
        pass


class PipelineRegistry:
    def __init__(self) -> None:
        self._pipelines: dict[str, BasePipeline] = {}

    def register(self, pipeline: BasePipeline) -> None:
        pipeline_id = pipeline.metadata.pipeline_id
        if pipeline_id in self._pipelines:
            raise ValueError(f"pipeline already registered: {pipeline_id}")
        self._pipelines[pipeline_id] = pipeline

    def get(self, pipeline_id: str) -> BasePipeline:
        try:
            return self._pipelines[pipeline_id]
        except KeyError as exc:
            raise KeyError(f"unknown pipeline: {pipeline_id}") from exc

    def list_pipelines(self) -> Sequence[PipelineMetadata]:
        return [pipeline.metadata for pipeline in self._pipelines.values()]
