from abc import ABC, abstractmethod
from collections.abc import Iterable, Sequence
from enum import Enum

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.contracts import PipelineInput, RecognitionDomain, UnifiedResult


class PipelineHealth(str, Enum):
    HEALTHY = "healthy"
    DEGRADED = "degraded"
    UNAVAILABLE = "unavailable"


class PipelineMetadata(BaseModel):
    model_config = ConfigDict(extra="forbid")

    pipeline_id: str = Field(min_length=1)
    supported_domains: list[RecognitionDomain] = Field(min_length=1)
    version: str = Field(min_length=1)
    capabilities: list[str] = Field(default_factory=list)
    health_status: PipelineHealth = PipelineHealth.HEALTHY
    health_message: str | None = None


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
        self._pipelines: dict[tuple[RecognitionDomain, str], BasePipeline] = {}

    def register(
        self,
        pipeline: BasePipeline,
        domain: RecognitionDomain | None = None,
    ) -> None:
        metadata = pipeline.metadata
        domains = (domain,) if domain is not None else tuple(metadata.supported_domains)
        if len(set(domains)) != len(domains):
            raise ValueError(
                f"pipeline {metadata.pipeline_id!r} lists a domain more than once"
            )
        if domain is not None and domain not in metadata.supported_domains:
            raise ValueError(
                f"pipeline {metadata.pipeline_id!r} does not support {domain.value}"
            )

        duplicates = [
            (registered_domain, metadata.pipeline_id)
            for registered_domain in domains
            if (registered_domain, metadata.pipeline_id) in self._pipelines
        ]
        if duplicates:
            domain_name, pipeline_name = duplicates[0]
            raise ValueError(
                f"pipeline already registered for "
                f"{domain_name.value}/{pipeline_name}"
            )

        for registered_domain in domains:
            self._pipelines[(registered_domain, metadata.pipeline_id)] = pipeline

    def get(self, pipeline_id: str) -> BasePipeline:
        matches = self._unique_pipelines(
            pipeline
            for (_, name), pipeline in self._pipelines.items()
            if name == pipeline_id
        )
        if not matches:
            raise KeyError(f"unknown pipeline: {pipeline_id}")
        if len(matches) > 1:
            raise KeyError(f"pipeline name is ambiguous across domains: {pipeline_id}")
        return matches[0]

    def get_by_domain(
        self,
        domain: RecognitionDomain,
        name: str,
    ) -> BasePipeline:
        try:
            return self._pipelines[(domain, name)]
        except KeyError as exc:
            raise KeyError(f"unknown pipeline for {domain.value}: {name}") from exc

    def get_for_domain(self, domain: RecognitionDomain) -> Sequence[BasePipeline]:
        return self._unique_pipelines(
            pipeline
            for (registered_domain, _), pipeline in self._pipelines.items()
            if registered_domain is domain
        )

    def list_pipelines(self) -> Sequence[PipelineMetadata]:
        return [
            pipeline.metadata
            for pipeline in self._unique_pipelines(self._pipelines.values())
        ]

    def execute(
        self,
        domain: RecognitionDomain,
        name: str,
        pipeline_input: PipelineInput,
    ) -> UnifiedResult:
        pipeline = self.get_by_domain(domain, name)
        metadata = pipeline.metadata
        if metadata.health_status is PipelineHealth.UNAVAILABLE:
            detail = f": {metadata.health_message}" if metadata.health_message else ""
            raise RuntimeError(f"pipeline {name!r} is unavailable{detail}")

        result = pipeline.recognize(pipeline_input)
        if not isinstance(result, UnifiedResult):
            raise TypeError(f"pipeline {name!r} did not return a UnifiedResult")
        if result.domain is not None and result.domain is not domain:
            raise ValueError(
                f"pipeline {name!r} returned {result.domain.value} "
                f"for requested domain {domain.value}"
            )
        return result

    @staticmethod
    def _unique_pipelines(pipelines: Iterable[BasePipeline]) -> list[BasePipeline]:
        unique: list[BasePipeline] = []
        seen: set[int] = set()
        for pipeline in pipelines:
            identity = id(pipeline)
            if identity not in seen:
                unique.append(pipeline)
                seen.add(identity)
        return unique
